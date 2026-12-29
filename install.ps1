& {
  $ErrorActionPreference = "Stop"
  $ProgressPreference = "SilentlyContinue"
  $feed = if ($env:BLOODCAST_FEED) { $env:BLOODCAST_FEED } else { "https://github.com/alexeira/bloodcast/releases/latest/download" }
  $publicKey = "MFkwEwYHKoZIzj0CAQYIKoZIzj0DAQcDQgAEi6DPbUTesMRFsW9ATlIFGXHk880X8oon/ijXKdwANiDubYyXqmivVP4V/breOe2wnRWowxVYD3JH4S/tRNNePQ=="
  $description = "update-windows.json"
  $pack = "Bloodcast-windows.zip"
  $place = Join-Path $env:LOCALAPPDATA "Programs\Bloodcast"
  $shortcut = Join-Path ([Environment]::GetFolderPath("Programs")) "Bloodcast.lnk"

  function Get-Piece($name, $work) {
    $to = Join-Path $work $name
    if (Test-Path -LiteralPath $feed -PathType Container) { Copy-Item -LiteralPath (Join-Path $feed $name) $to; return }
    try { Invoke-WebRequest -UseBasicParsing "$feed/$name" -OutFile $to } catch { throw "bloodcast could not be downloaded. is there a connection?" }
  }

  function Get-SignatureNumber([byte[]]$signature, [int]$at) {
    if ($at + 1 -ge $signature.Length -or $signature[$at] -ne 2) { return $null }
    $length = [int]$signature[$at + 1]
    if ($length -lt 1 -or $length -gt 33 -or $at + 2 + $length -gt $signature.Length) { return $null }
    $number = [byte[]]$signature[($at + 2)..($at + 1 + $length)]
    if ($number[0] -ge 0x80) { return $null }
    if ($number[0] -eq 0) {
      if ($length -eq 1 -or $number[1] -lt 0x80) { return $null }
      $number = [byte[]]$number[1..($length - 1)]
    }
    if ($number.Length -gt 32) { return $null }
    $whole = New-Object byte[] 32
    [Array]::Copy($number, 0, $whole, 32 - $number.Length, $number.Length)
    @{ Bytes = $whole; Next = $at + 2 + $length }
  }

  function Test-Signed([byte[]]$words, $signatureFile) {
    $signature = [IO.File]::ReadAllBytes($signatureFile)
    if ($signature.Length -lt 8 -or $signature.Length -gt 72 -or $signature[0] -ne 0x30 -or $signature[1] -ne $signature.Length - 2) { return $false }
    $r = Get-SignatureNumber $signature 2
    if (-not $r) { return $false }
    $s = Get-SignatureNumber $signature $r.Next
    if (-not $s -or $s.Next -ne $signature.Length) { return $false }
    $encoded = [Convert]::FromBase64String($publicKey)
    $point = [byte[]]$encoded[($encoded.Length - 64)..($encoded.Length - 1)]
    $blob = [byte[]]((0x45, 0x43, 0x53, 0x31, 32, 0, 0, 0) + $point)
    $key = [Security.Cryptography.CngKey]::Import($blob, [Security.Cryptography.CngKeyBlobFormat]::EccPublicBlob)
    $check = New-Object Security.Cryptography.ECDsaCng $key
    try {
      $check.VerifyData($words, [byte[]]($r.Bytes + $s.Bytes), [Security.Cryptography.HashAlgorithmName]::SHA256)
    } finally { $check.Dispose(); $key.Dispose() }
  }

  function Test-Open {
    $inside = $place + "\"
    [bool](Get-Process Bloodcast, bloodcast-cli -ErrorAction SilentlyContinue | Where-Object { $_.Path -and $_.Path.StartsWith($inside, [StringComparison]::OrdinalIgnoreCase) })
  }

  function Get-InstalledBuild {
    try { [uint64](Get-Content -Raw -LiteralPath (Join-Path $place "RELEASE.json") | ConvertFrom-Json).build } catch { [uint64]0 }
  }

  function Test-Foreign {
    if (-not (Test-Path -LiteralPath $place)) { return $false }
    if ((Test-Path -LiteralPath (Join-Path $place "Bloodcast.exe") -PathType Leaf) -or (Test-Path -LiteralPath (Join-Path $place "RELEASE.json") -PathType Leaf)) { return $false }
    [bool](Get-ChildItem -Force -LiteralPath $place | Select-Object -First 1)
  }

  function Move-Folder($from, $to) {
    for ($try = 1; ; $try++) {
      try { [IO.Directory]::Move($from, $to); return } catch { if ($try -ge 10) { throw } }
      Start-Sleep -Milliseconds 300
    }
  }

  function Add-Shortcut {
    $link = (New-Object -ComObject WScript.Shell).CreateShortcut($shortcut)
    $link.TargetPath = Join-Path $place "Bloodcast.exe"
    $link.WorkingDirectory = $place
    $link.Description = "Record the screen, with a camera that follows you"
    $link.Save()
  }

  function Install-Bloodcast($work) {
    if (-not [Environment]::Is64BitOperatingSystem) { throw "bloodcast needs a 64-bit Windows." }
    Write-Host "`n  downloading bloodcast"
    foreach ($name in $description, "$description.sig") { Get-Piece $name $work }
    $told = Join-Path $work $description
    $words = [IO.File]::ReadAllBytes($told)
    if (-not (Test-Signed $words "$told.sig")) { throw "the release is not signed by bloodcast. nothing was installed." }
    $release = [Text.Encoding]::UTF8.GetString($words) | ConvertFrom-Json
    if ($release.system -ne "windows") { throw "the release is not for Windows. nothing was installed." }
    if ([Environment]::OSVersion.Version.Build -lt $release.windows) { throw "bloodcast needs Windows 11." }
    if ([uint64]$release.build -lt (Get-InstalledBuild)) { throw "a newer bloodcast is installed already. nothing was changed." }
    Get-Piece $pack $work
    $zip = Join-Path $work $pack
    if ((Get-Item -LiteralPath $zip).Length -ne $release.size -or (Get-FileHash -LiteralPath $zip -Algorithm SHA256).Hash -ne $release.sha256) { throw "the download arrived damaged. nothing was installed." }
    Add-Type -AssemblyName System.IO.Compression.FileSystem
    $parent = Split-Path $place
    New-Item -ItemType Directory -Force $parent | Out-Null
    $new = Join-Path $parent ".bloodcast-new-$([Guid]::NewGuid())"
    $old = Join-Path $parent ".bloodcast-old-$([Guid]::NewGuid())"
    try {
      [IO.Compression.ZipFile]::ExtractToDirectory($zip, $new)
      $app = Join-Path $new "Bloodcast"
      foreach ($file in "Bloodcast.exe", "bloodcast-cli.exe", "vcruntime140.dll", "RELEASE.json", "assets\mark.png") {
        if (-not (Test-Path -LiteralPath (Join-Path $app $file) -PathType Leaf)) { throw "the app is not whole: $file is missing. nothing was installed." }
      }
      if (Test-Open) { throw "bloodcast is open. close it and try again." }
      $before = Test-Path -LiteralPath $place
      if ($before) { try { Move-Folder $place $old } catch { throw "another program is using the files of bloodcast. close it and try again. nothing was changed." } }
      try { Move-Folder $app $place } catch {
        $why = $_.Exception.Message
        if ($before) { try { Move-Folder $old $place } catch { throw "bloodcast could not be put in place: $why the one you had is whole in $old" } }
        throw "bloodcast could not be put in place: $why nothing was changed."
      }
      Remove-Item -Recurse -Force -LiteralPath $old -ErrorAction SilentlyContinue
    } finally {
      Remove-Item -Recurse -Force -LiteralPath $new -ErrorAction SilentlyContinue
    }
    Add-Shortcut
    Write-Host "  bloodcast $($release.version) is in $place, and its signature is good."
    Write-Host "  it is in the start menu, and it looks for updates by itself.`n"
    if (-not $env:BLOODCAST_DO_NOT_OPEN) { Start-Process (Join-Path $place "Bloodcast.exe") }
  }

  function Remove-Bloodcast {
    Remove-Item -Recurse -Force -LiteralPath $place -ErrorAction SilentlyContinue
    if (Test-Path -LiteralPath $place) { throw "$place could not be removed." }
    Remove-Item -Force -LiteralPath $shortcut -ErrorAction SilentlyContinue
    Write-Host "`n  bloodcast is gone. your recordings and settings are where they were.`n"
  }

  $turn = New-Object Threading.Mutex $false, "Local\bloodcast-install"
  $mine = $false
  $protocols = [Net.ServicePointManager]::SecurityProtocol
  $work = Join-Path ([IO.Path]::GetTempPath()) "bloodcast-install-$([Guid]::NewGuid())"
  New-Item -ItemType Directory $work | Out-Null
  try {
    try { $mine = $turn.WaitOne(0) } catch [Threading.AbandonedMutexException] { $mine = $true }
    if (-not $mine) { throw "bloodcast is being installed in another window." }
    [Net.ServicePointManager]::SecurityProtocol = $protocols -bor [Net.SecurityProtocolType]::Tls12
    if (Test-Open) { throw "bloodcast is open. close it and try again." }
    if (Test-Foreign) { throw "$place holds something that is not bloodcast. move it and try again. nothing was changed." }
    if ($env:BLOODCAST_REMOVE) { Remove-Bloodcast } else { Install-Bloodcast $work }
  } catch {
    Write-Host "`n  $($_.Exception.Message)`n" -ForegroundColor Red
    if ($env:BLOODCAST_STRICT) { throw }
  } finally {
    if ($mine) { $turn.ReleaseMutex() }
    $turn.Dispose()
    [Net.ServicePointManager]::SecurityProtocol = $protocols
    Remove-Item -Recurse -Force -LiteralPath $work -ErrorAction SilentlyContinue
  }
}

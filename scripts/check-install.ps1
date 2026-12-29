$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$script = Join-Path $PSScriptRoot "..\install.ps1"
$place = Join-Path $env:LOCALAPPDATA "Programs\Bloodcast"
$shortcut = Join-Path ([Environment]::GetFolderPath("Programs")) "Bloodcast.lnk"
$lab = Join-Path ([IO.Path]::GetTempPath()) "bloodcast-check-install-$PID"
$published = "https://github.com/alexeira/bloodcast/releases/latest/download"
$env:BLOODCAST_DO_NOT_OPEN = "1"
$env:BLOODCAST_STRICT = "1"

function Stop-Unless($ok, $what) { if (-not $ok) { throw "check-install: $what" }; Write-Host "ok $what" }

function Install-From($feed) {
  $env:BLOODCAST_FEED = $feed
  try { Get-Content -Raw $script | Invoke-Expression; "" } catch { $_.Exception.Message }
}

function New-Feed($name) {
  $to = Join-Path $lab $name
  Copy-Item -Recurse (Join-Path $lab "good") $to
  $to
}

function Get-Print { (Get-ChildItem -Recurse -File $place | Get-FileHash | ForEach-Object { $_.Hash }) -join "" }

New-Item -ItemType Directory -Force (Join-Path $lab "good") | Out-Null
try {
  foreach ($file in "update-windows.json", "update-windows.json.sig", "Bloodcast-windows.zip") {
    Invoke-WebRequest -UseBasicParsing "$published/$file" -OutFile (Join-Path $lab "good\$file")
  }

  $said = Install-From $published
  Stop-Unless ($said -eq "" -and (Test-Path "$place\Bloodcast.exe") -and (Test-Path $shortcut)) "installs the published release $said"
  Stop-Unless (-not (Get-Item "$place\Bloodcast.exe" -Stream Zone.Identifier -ErrorAction SilentlyContinue)) "leaves no mark of the web"
  & "$place\bloodcast-cli.exe" get-status | Out-Null
  Stop-Unless ($LASTEXITCODE -eq 0) "what it installed runs"
  $whole = Get-Print

  New-Item "$place\left-from-before.txt" | Out-Null
  $said = Install-From (Join-Path $lab "good")
  Stop-Unless ($said -eq "" -and (Get-Print) -eq $whole) "replaces the one there was $said"

  $feed = New-Feed "changed"
  $words = [IO.File]::ReadAllText("$feed\update-windows.json").Replace('"build":2', '"build":3')
  [IO.File]::WriteAllText("$feed\update-windows.json", $words)
  $said = Install-From $feed
  Stop-Unless ($said -like "*not signed*" -and (Get-Print) -eq $whole) "refuses a description that was changed"

  $feed = New-Feed "resigned"
  $other = [Security.Cryptography.ECDsa]::Create()
  $other.KeySize = 256
  $raw = $other.SignData([IO.File]::ReadAllBytes("$feed\update-windows.json"), [Security.Cryptography.HashAlgorithmName]::SHA256)
  $halves = foreach ($from in 0, 32) {
    $half = [byte[]]$raw[$from..($from + 31)]
    if ($half[0] -ge 0x80) { $half = [byte[]](@(0) + $half) }
    , [byte[]](@(2, $half.Length) + $half)
  }
  $both = [byte[]]($halves[0] + $halves[1])
  [IO.File]::WriteAllBytes("$feed\update-windows.json.sig", [byte[]](@(0x30, $both.Length) + $both))
  $said = Install-From $feed
  Stop-Unless ($said -like "*not signed*" -and (Get-Print) -eq $whole) "refuses another key"

  foreach ($bad in @(), @(0x30), @(0x30, 6, 2, 1, 1, 2, 1, 1), (1..72)) {
    $feed = New-Feed "sig$(@($bad).Count)-$([Guid]::NewGuid())"
    [IO.File]::WriteAllBytes("$feed\update-windows.json.sig", [byte[]]$bad)
    $said = Install-From $feed
    Stop-Unless ($said -like "*not signed*" -and (Get-Print) -eq $whole) "refuses a signature of $(@($bad).Count) bytes that is none"
  }

  $feed = New-Feed "damaged"
  $bytes = [IO.File]::ReadAllBytes("$feed\Bloodcast-windows.zip")
  $bytes[5000] = $bytes[5000] -bxor 1
  [IO.File]::WriteAllBytes("$feed\Bloodcast-windows.zip", $bytes)
  $said = Install-From $feed
  Stop-Unless ($said -like "*damaged*" -and (Get-Print) -eq $whole) "refuses a download with one bit changed"

  $said = Install-From "http://127.0.0.1:9"
  Stop-Unless ($said -like "*could not be downloaded*" -and (Get-Print) -eq $whole) "says that there is no connection"

  $open = Start-Process "$place\bloodcast-cli.exe" "serve --port 4599" -PassThru -WindowStyle Hidden
  Start-Sleep 2
  $said = Install-From (Join-Path $lab "good")
  Stop-Process $open -Force
  $open.WaitForExit()
  Stop-Unless ($said -like "*is open*" -and (Get-Print) -eq $whole) "does not touch one that is open"

  $env:BLOODCAST_REMOVE = "1"
  $said = Install-From $published
  Remove-Item Env:BLOODCAST_REMOVE
  Stop-Unless ($said -eq "" -and -not (Test-Path $place) -and -not (Test-Path $shortcut)) "takes it away $said"
  Stop-Unless (-not (Get-ChildItem -Force (Split-Path $place) -Filter ".bloodcast-*")) "leaves nothing behind"
} finally {
  Remove-Item -Recurse -Force $lab -ErrorAction SilentlyContinue
}

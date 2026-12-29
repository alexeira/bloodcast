# Builds a test copy of Bloodcast that trusts a throwaway key and a loopback feed, then drives the real
# updater through isolated copies. Nothing here touches the release key or the network.
# Needs: blood, tar.exe (Windows 10+), and scripts/windows-app.ps1's build prerequisites.
param([string]$Lab = "$env:TEMP\bloodcast-update-lab", [int]$Port = 18999)
$ErrorActionPreference = "Stop"
$repo = Split-Path -Parent $PSScriptRoot
$oldBuild = 202612261900
$newBuild = 202612262000
$oldVersion = "0.7.0-alpha"
$newVersion = "0.8.2-alpha"
$feedUrl = "http://127.0.0.1:$Port"
$exe = "Bloodcast.exe"

function Say-Stage($what) { Write-Host "update lab: $what" }
function Set-Mode($mode) { [IO.File]::WriteAllText("$Lab\mode", $mode); Remove-Item "$Lab\requests.log" -ErrorAction SilentlyContinue }
function Invoke-Tour($copy, $mode, $script, [string]$extraEnv = "") {
    Set-Mode $mode
    $dir = "$Lab\copies\$copy\Bloodcast"
    $settings = "$Lab/settings/$copy.json".Replace('\', '/')
    Remove-Item $settings -ErrorAction SilentlyContinue
    $env:BLOODCAST_TOUR_SETTINGS = $settings
    if ($extraEnv) { Set-Item "Env:$extraEnv" '1' }
    $stdout = "$Lab\$copy.out"; $stderr = "$Lab\$copy.err"
    $p = Start-Process -FilePath "$dir\$exe" -ArgumentList ('tour "' + $script + '"') -WorkingDirectory $Lab -PassThru -Wait -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError $stderr
    if ($extraEnv) { Remove-Item "Env:$extraEnv" -ErrorAction SilentlyContinue }
    $line = (Select-String -Path $stdout -Pattern '^sheet=' | Select-Object -Last 1).Line
    $build = (Get-Content "$dir\RELEASE.json" -Raw | ConvertFrom-Json).build
    Write-Host ("$copy [$mode] exit=$($p.ExitCode) build=$build $line")
}

if (Test-Path $Lab) { Remove-Item -Recurse -Force $Lab }
New-Item -ItemType Directory -Force "$Lab\feed\bad", "$Lab\feed\badhash", "$Lab\src", "$Lab\settings", "$Lab\appdata\Bloodcast" | Out-Null
$env:APPDATA = "$Lab\appdata"
Set-Mode good

Say-Stage "generating a throwaway P-256 key"
$ecdsa = [System.Security.Cryptography.ECDsa]::Create([System.Security.Cryptography.ECCurve+NamedCurves]::nistP256)
$public = $ecdsa.ExportParameters($false)
function Hex-Of([byte[]]$bytes) { ($bytes | ForEach-Object { $_.ToString("x2") }) -join "" }
$pub = "04" + (Hex-Of $public.Q.X) + (Hex-Of $public.Q.Y)

function Add-DerInt($body, [byte[]]$raw) {
    $at = 0
    while ($at -lt 31 -and $raw[$at] -eq 0) { $at++ }
    $len = 32 - $at
    $pad = if (($raw[$at] -band 0x80) -ne 0) { 1 } else { 0 }
    $body.Add([byte]2)
    $body.Add([byte]($len + $pad))
    if ($pad) { $body.Add([byte]0) }
    for ($k = $at; $k -lt 32; $k++) { $body.Add($raw[$k]) }
}
function Sign-Der([byte[]]$data) {
    $raw = $ecdsa.SignData($data, [System.Security.Cryptography.HashAlgorithmName]::SHA256)
    if ($raw.Length -ne 64) { return ,$raw }
    $body = New-Object 'System.Collections.Generic.List[byte]'
    Add-DerInt $body $raw[0..31]
    Add-DerInt $body $raw[32..63]
    $out = New-Object byte[] ($body.Count + 2)
    $out[0] = 0x30
    $out[1] = [byte]$body.Count
    $body.CopyTo($out, 2)
    return ,$out
}
function Write-Signed([string]$path, [string]$json) {
    [IO.File]::WriteAllText($path, $json)
    $sig = Sign-Der ([IO.File]::ReadAllBytes($path))
    [IO.File]::WriteAllBytes("$path.sig", $sig)
}

Say-Stage "copying the source and putting the test key in src/update.blood"
robocopy $repo "$Lab\src" /E /XD .git .omp dist Bloodcast.app /XF Bloodcast.exe | Out-Null
(Get-Content "$Lab\src\src\update.blood") -replace '^const UPDATE_KEY: str = "[0-9a-f]+"$', "const UPDATE_KEY: str = `"$pub`"" |
    Set-Content "$Lab\src\src\update.blood"

Say-Stage "building the old copy with a loopback feed"
& "$Lab\src\scripts\windows-app.ps1" -Out "$Lab\build" -Feed $feedUrl -Build $oldBuild -Commit updatelab
$old = "$Lab\build\Bloodcast"
foreach ($name in "off", "press", "auto", "badsig", "badhash", "cut", "cancel", "readonly") {
    New-Item -ItemType Directory -Force "$Lab\copies\$name" | Out-Null
    Copy-Item -Recurse $old "$Lab\copies\$name\Bloodcast"
}

Say-Stage "making the newer copy and signing its description with the test key"
Copy-Item -Recurse $old "$Lab\feed\Bloodcast"
$release = Get-Content "$Lab\feed\Bloodcast\RELEASE.json" -Raw | ConvertFrom-Json
$release.version = $newVersion
$release.build = $newBuild
$release.feed = $feedUrl
[IO.File]::WriteAllText("$Lab\feed\Bloodcast\RELEASE.json", ($release | ConvertTo-Json -Compress))
& "$env:SystemRoot\System32\tar.exe" -a -c -f "$Lab\feed\Bloodcast.zip" -C "$Lab\feed" Bloodcast
if ($LASTEXITCODE -ne 0) { throw "tar could not make the test release zip" }
$sha = (Get-FileHash "$Lab\feed\Bloodcast.zip" -Algorithm SHA256).Hash.ToLower()
$size = (Get-Item "$Lab\feed\Bloodcast.zip").Length
$json = "{`"system`":`"windows`",`"version`":`"$newVersion`",`"build`":$newBuild,`"sha256`":`"$sha`",`"size`":$size,`"windows`":22000}"
Write-Signed "$Lab\feed\update-windows.json" $json
$badSha = "0" * 64
Write-Signed "$Lab\feed\badhash\update-windows.json" ($json -replace $sha, $badSha)
[IO.File]::WriteAllText("$Lab\feed\bad\update-windows.json", ($json -replace [string]$newBuild, [string]($newBuild + 1)))
Copy-Item "$Lab\feed\update-windows.json.sig" "$Lab\feed\bad\update-windows.json.sig"

Say-Stage "starting the loopback feed on port $Port"
$feed = Start-Process blood -ArgumentList "run `"$PSScriptRoot\update-test-feed.blood`" -- `"$($Lab.Replace('\', '/'))`" $Port" -PassThru -WindowStyle Hidden
try {
    Set-Mode "good"
    foreach ($i in 1..120) { try { Invoke-WebRequest "$feedUrl/update-windows.json" -UseBasicParsing | Out-Null; break } catch { Start-Sleep -Milliseconds 500 } }
    # The menu has five rows on a tour (no cameras): Version is row 4, then Settings. The update pill sits at 466,30.
    Invoke-Tour "off" "good" "wait 4.2; bar; say; wait 2; say"
    Invoke-Tour "press" "good" "wait 4.2; bar; click 466 30; wait 2.5; say; click 50 30; wait 0.6"
    Invoke-Tour "auto" "good" "wait 0.5; bar; click 444 30; wait 0.25; menu; click 135 140; wait 0.35; settings; click 980 231; wait 0.2; click 1012 168; wait 4.5; bar; say; click 50 30; wait 0.6"
    Invoke-Tour "badsig" "badsig" "wait 4.2; bar; click 444 30; wait 0.25; menu; click 135 140; wait 0.35; settings; click 500 618; wait 0.8; say"
    Invoke-Tour "badhash" "badhash" "wait 4.2; bar; click 466 30; wait 1.5; say"
    Invoke-Tour "cut" "cut" "wait 4.2; bar; click 466 30; wait 1.5; say"
    Invoke-Tour "cancel" "slow" "wait 4.2; bar; click 539 30; wait 0.25; menu; click 135 140; wait 0.35; settings; click 500 359; wait 0.7; click 458 359; wait 1.0; say"
    Say-Stage "read-only copy: deny writes, press the update pill, then restore the permissions"
    Set-Mode "good"
    $ro = "$Lab\copies\readonly\Bloodcast"
    & icacls $ro /deny "$($env:USERNAME):(OI)(CI)(WD,AD,WA)" | Out-Null
    try {
        $env:BLOODCAST_TOUR_SETTINGS = "$Lab/settings/readonly.json"
        Remove-Item $env:BLOODCAST_TOUR_SETTINGS -ErrorAction SilentlyContinue
        $stdout = "$Lab\readonly.out"
        Start-Process -FilePath "$ro\$exe" -ArgumentList 'tour "wait 4.2; bar; click 466 30; wait 1.0; say"' -WorkingDirectory $Lab -PassThru -Wait -WindowStyle Hidden -RedirectStandardOutput $stdout -RedirectStandardError "$Lab\readonly.err" | Out-Null
        $line = (Select-String -Path $stdout -Pattern '^sheet=' | Select-Object -Last 1).Line
        $build = (Get-Content "$ro\RELEASE.json" -Raw | ConvertFrom-Json).build
        Write-Host ("readonly [good] build=$build $line")
    } finally {
        & icacls $ro /remove:d "$($env:USERNAME)" | Out-Null
    }
} finally {
    # Its program is a child of `blood run`, which stopping that one would leave behind.
    Set-Mode "stop"
    try { Invoke-WebRequest "$feedUrl/update-windows.json" -UseBasicParsing | Out-Null } catch {}
    if ($feed -and !$feed.WaitForExit(5000)) { Stop-Process -Id $feed.Id -Force }
}

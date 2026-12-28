# What only a Windows machine can say: that the app builds, that Direct3D takes its shaders, and that its tests pass.
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
$scratch = Join-Path ([IO.Path]::GetTempPath()) "bloodcast-check"
Remove-Item -Recurse -Force $scratch -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force "$scratch\shaders" | Out-Null

blood pkg fetch
if ($LASTEXITCODE -ne 0) { throw "check: the packages did not arrive" }
blood build -o "$scratch\Bloodcast.exe"
if ($LASTEXITCODE -ne 0) { throw "check: the build failed" }

# A program with windows is not waited for unless asked, and says nothing to the terminal.
$run = Start-Process "$scratch\Bloodcast.exe" "bake-shaders $scratch\shaders" -NoNewWindow -Wait -PassThru -RedirectStandardOutput "$scratch\out.txt" -RedirectStandardError "$scratch\err.txt"
Get-Content "$scratch\out.txt", "$scratch\err.txt"
# Nothing is drawn without them, so the tests would only repeat it.
if ($run.ExitCode -ne 0) { throw "check: the shaders do not compile" }
Write-Output "ok: $((Get-ChildItem "$scratch\shaders").Count) shaders"

# The rest of the tests run on the Mac and on Linux. Here every one that draws compiles the shaders again without a
# graphics card, which takes half an hour in all. Those tagged need that card, or a machine as quick as one that has it.
$env:BLOOD_TEST_TIMEOUT_MS = "360000"
$env:BLOODCAST_TEST_PROGRAM = "$scratch\Bloodcast.exe"
$tests = @(Get-ChildItem src\win\*_tests.blood) + (Get-Item src\shortcuts_tests.blood) | ForEach-Object { "./" + (Resolve-Path -Relative $_).TrimStart(".\").Replace("\", "/") }
blood test @tests --skip-tag graphics-card
if ($LASTEXITCODE -ne 0) { throw "check: the tests failed" }

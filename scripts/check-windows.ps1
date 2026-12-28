# What only a Windows machine can say: that the app builds, that Direct3D takes its shaders, and that its tests pass.
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
$scratch = Join-Path ([IO.Path]::GetTempPath()) "bloodcast-check"
Remove-Item -Recurse -Force $scratch -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force "$scratch\shaders" | Out-Null
$failed = @()

blood pkg fetch
if ($LASTEXITCODE -ne 0) { throw "check: the packages did not arrive" }
blood build -o "$scratch\Bloodcast.exe"
if ($LASTEXITCODE -ne 0) { throw "check: the build failed" }

# A program with windows is not waited for unless asked, and says nothing to the terminal.
$run = Start-Process "$scratch\Bloodcast.exe" "bake-shaders $scratch\shaders" -NoNewWindow -Wait -PassThru -RedirectStandardOutput "$scratch\out.txt" -RedirectStandardError "$scratch\err.txt"
Get-Content "$scratch\out.txt", "$scratch\err.txt"
if ($run.ExitCode -ne 0) { $failed += "the shaders do not compile" } else { Write-Output "ok: $((Get-ChildItem "$scratch\shaders").Count) shaders" }

blood test
if ($LASTEXITCODE -ne 0) { $failed += "the tests failed" }

if ($failed) { throw "check: $($failed -join ', and ')" }

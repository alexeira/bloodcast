$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
$scratch = Join-Path ([IO.Path]::GetTempPath()) "bloodcast-check"
Remove-Item -Recurse -Force $scratch -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force "$scratch\shaders" | Out-Null

blood pkg fetch
if ($LASTEXITCODE -ne 0) { throw "check: the packages did not arrive" }
blood build -o "$scratch\Bloodcast.exe"
if ($LASTEXITCODE -ne 0) { throw "check: the build failed" }

function Invoke-App([string]$arguments) {
  $run = Start-Process "$scratch\Bloodcast.exe" $arguments -NoNewWindow -Wait -PassThru -RedirectStandardOutput "$scratch\out.txt" -RedirectStandardError "$scratch\err.txt"
  Get-Content "$scratch\out.txt", "$scratch\err.txt"
  if ($run.ExitCode -ne 0) { throw "check: $arguments ended with $($run.ExitCode)" }
}
Invoke-App "bake-shaders $scratch\shaders"
(Get-ChildItem "$scratch\shaders").Name
blood test
Write-Output "tests ended with $LASTEXITCODE"

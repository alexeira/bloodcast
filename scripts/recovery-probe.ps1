# Builds Bloodcast, runs the throwaway Windows recovery probe, and opens its plain text report.
# The probe writes only synthetic media in the report folder and removes the video files when it ends.
param(
    [string]$Out = "$env:TEMP\bloodcast-recovery-probe-build",
    [string]$Report = "$env:TEMP\bloodcast-recovery-probe-report"
)
$ErrorActionPreference = "Stop"
& (Join-Path $PSScriptRoot "windows-app.ps1") -Out $Out
$cli = Join-Path $Out "Bloodcast\bloodcast-cli.exe"
if (-not (Test-Path -LiteralPath $cli)) { throw "recovery-probe: the build did not make $cli" }
New-Item -ItemType Directory -Force -Path $Report | Out-Null
& $cli "recovery-probe" $Report
if ($LASTEXITCODE -ne 0) { throw "recovery-probe: the probe failed (exit $LASTEXITCODE)" }
$file = Join-Path $Report "recovery-probe.txt"
if (-not (Test-Path -LiteralPath $file)) { throw "recovery-probe: the report was not written" }
Invoke-Item -LiteralPath $file

$ErrorActionPreference = 'Stop'
(Get-Process -Id $PID).PriorityClass = 'BelowNormal'
Set-Location (Split-Path $PSScriptRoot)
Remove-Item -ErrorAction Ignore test.mp4, test.json
$pattern = Start-Process .\winrec.exe -ArgumentList 'pattern --seconds 12' -RedirectStandardOutput pattern.txt -PassThru -NoNewWindow
try {
  Start-Sleep -Milliseconds 700
  $id = .\winrec.exe list | Select-String -SimpleMatch 'winrec-test-pattern' | % { ($_.Line -split ' ')[1] }
  if (!$id) { "no test window: $(Get-Content pattern.txt)"; exit 1 }
  Get-Content pattern.txt
  .\winrec.exe record --window $id --seconds 10 --out test.mp4 --simulate-clicks 2,5,8
  "record exit $LASTEXITCODE"
} finally {
  if (!$pattern.WaitForExit(5000)) { $pattern.Kill() }
}

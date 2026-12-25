(Get-Process -Id $PID).PriorityClass = 'BelowNormal'
Set-Location (Split-Path $PSScriptRoot)
.\winrec.exe pattern --seconds 1
"pattern exit $LASTEXITCODE"

$ErrorActionPreference = 'Stop'
(Get-Process -Id $PID).PriorityClass = 'BelowNormal'
$env:PATH = "$env:LOCALAPPDATA\Programs\Blood\bin;C:\Program Files\LLVM\bin;$env:PATH"
Set-Location (Split-Path $PSScriptRoot)
blood build winrec.main -o winrec.exe
"build exit $LASTEXITCODE"

# What only a Windows machine can say: that the app builds, that Direct3D takes its shaders, and that its tests pass.
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
$scratch = Join-Path ([IO.Path]::GetTempPath()) "bloodcast-check"
Remove-Item -Recurse -Force $scratch -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force "$scratch\shaders" | Out-Null

blood pkg fetch
if ($LASTEXITCODE -ne 0) { throw "check: the packages did not arrive" }
blood build bloodcast.main -o "$scratch\Bloodcast.exe"
if ($LASTEXITCODE -ne 0) { throw "check: the build failed" }

# A program with windows is not waited for unless asked, and says nothing to the terminal.
$run = Start-Process "$scratch\Bloodcast.exe" "bake-shaders $scratch\shaders" -NoNewWindow -Wait -PassThru -RedirectStandardOutput "$scratch\out.txt" -RedirectStandardError "$scratch\err.txt"
Get-Content "$scratch\out.txt", "$scratch\err.txt"
# Nothing is drawn without them, so the tests would only repeat it.
if ($run.ExitCode -ne 0) { throw "check: the shaders do not compile" }
Write-Output "ok: $((Get-ChildItem "$scratch\shaders").Count) shaders"

# The recovery kill child is a second program in the same package. A second main can open std.Unsafe only
# while the manifest names no default entry, so remove that line for its build and put it back.
$manifestPath = Join-Path (Get-Location) "package.blood"
$manifest = [IO.File]::ReadAllText($manifestPath)
try {
    [IO.File]::WriteAllText($manifestPath, ($manifest -replace '(?m)^[ \t]*entry: "bloodcast\.main"[ \t]*\r?\n', ""))
    blood build bloodcast.recovery_child.main -o "$scratch\recovery-test-child.exe"
    if ($LASTEXITCODE -ne 0) { throw "check: the recovery test child did not build" }
} finally {
    [IO.File]::WriteAllText($manifestPath, $manifest)
}

# The rest of the tests run on the Mac and on Linux. Here every one that draws compiles the shaders again without a
# graphics card, which takes half an hour in all. Those tagged need that card, or a machine as quick as one that has it.
$env:BLOOD_TEST_TIMEOUT_MS = "360000"
$env:BLOODCAST_RECOVERY_CHILD = "$scratch\recovery-test-child.exe"
$tests = @(Get-ChildItem src\win\*_tests.blood) + (Get-Item src\shortcuts_tests.blood) | ForEach-Object { "./" + (Resolve-Path -Relative $_).TrimStart(".\").Replace("\", "/") }
blood test @tests --skip-tag graphics-card
if ($LASTEXITCODE -ne 0) { throw "check: the tests failed" }

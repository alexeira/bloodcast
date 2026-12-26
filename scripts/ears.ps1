param([Parameter(Mandatory = $true)][string]$Out)
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
$Out = $ExecutionContext.SessionState.Path.GetUnresolvedProviderPathFromPSPath($Out)
Set-Location (Join-Path $PSScriptRoot "..")

$commit = "c331e9ca30b539cb5104150cabd654b6d6cd011c"
$sha256 = "eb9477674d4688b6ceb2681730b1ebb7967c14330e951a8dd30a925feaa11643"
$vadUrl = "https://huggingface.co/ggml-org/whisper-vad/resolve/9ffd54a1e1ee413ddf265af9913beaf518d1639b/ggml-silero-v6.2.0.bin"
$vadSha256 = "2aa269b785eeb53a82983a20501ddf7c1d9c48e33ab63a41391ac6c9f7fb6987"
$cache = if ($env:BLOODCAST_CACHE) { "$env:BLOODCAST_CACHE\ears" } else { "$env:LOCALAPPDATA\bloodcast-build\ears" }

function Stop-Unless($ok, $what) { if (-not $ok) { throw "ears: $what" } }

function Get-Hex($path) { (Get-FileHash -Algorithm SHA256 $path).Hash.ToLower() }

function Get-Pinned($url, $hash, $file, $what) {
  if ((Test-Path $file) -and (Get-Hex $file) -eq $hash) { return }
  Invoke-WebRequest -UseBasicParsing -UserAgent Bloodcast $url -OutFile "$file.part"
  Stop-Unless ((Get-Hex "$file.part") -eq $hash) "$what is not the pinned one"
  Move-Item -Force "$file.part" $file
}

function Find-CMake {
  $onPath = Get-Command cmake -ErrorAction SilentlyContinue
  if ($onPath) { return $onPath.Source }
  $found = Get-ChildItem "${env:ProgramFiles(x86)}\Microsoft Visual Studio\*\*\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe",
    "$env:ProgramFiles\Microsoft Visual Studio\*\*\Common7\IDE\CommonExtensions\Microsoft\CMake\CMake\bin\cmake.exe" -ErrorAction SilentlyContinue |
    Select-Object -Last 1
  Stop-Unless $found "cmake is needed to build the speech helper: add the CMake tools to Visual Studio Build Tools, or put cmake on the PATH"
  $found.FullName
}

$cmake = Find-CMake
New-Item -ItemType Directory -Force $cache, $Out | Out-Null
$archive = "$cache\whisper.cpp-$commit.tar.gz"
Get-Pinned "https://github.com/ggml-org/whisper.cpp/archive/$commit.tar.gz" $sha256 $archive "the source of whisper.cpp"
$vad = "$cache\silero-$vadSha256.bin"
Get-Pinned $vadUrl $vadSha256 $vad "the voice detector"

$source = "$cache\whisper.cpp-$commit"
if (-not (Test-Path "$source\.whole")) {
  Remove-Item -Recurse -Force $source -ErrorAction SilentlyContinue
  & "$env:SystemRoot\System32\tar.exe" -x -z -f $archive -C $cache
  Stop-Unless ($LASTEXITCODE -eq 0) "could not unpack the source"
  New-Item -ItemType File "$source\.whole" | Out-Null
}

$flags = (Get-Hex scripts\ears.ps1) + (Get-Hex ears\CMakeLists.txt) + (Get-Location).Path
$key = [BitConverter]::ToString([Security.Cryptography.SHA256]::Create().ComputeHash([Text.Encoding]::UTF8.GetBytes($flags))).Replace("-", "").Substring(0, 12).ToLower()
$forAnyProcessor = @{ name = "bloodcast-ears.exe"; dir = "x64"; avx2 = "OFF" }
$forProcessorsWithAvx2 = @{ name = "bloodcast-ears-avx2.exe"; dir = "avx2"; avx2 = "ON" }
$ErrorActionPreference = "Continue"
foreach ($variant in $forAnyProcessor, $forProcessorsWithAvx2) {
  $build = "$cache\$key-$($variant.dir)"
  $simd = "GGML_AVX", "GGML_AVX2", "GGML_FMA", "GGML_F16C", "GGML_BMI2" | ForEach-Object { "-D$_=$($variant.avx2)" }
  & $cmake -Wno-deprecated -S ears -B $build -A x64 "-DWHISPER_SOURCE=$($source.Replace('\', '/'))" "-DSILERO=$($vad.Replace('\', '/'))" "-DGGML_SSE42=ON" @simd > "$build.log"
  Stop-Unless ($LASTEXITCODE -eq 0) "could not configure the build: see $build.log"
  & $cmake --build $build --config Release --target bloodcast-ears --parallel ([Math]::Max(1, [int]$env:NUMBER_OF_PROCESSORS / 2)) >> "$build.log"
  Stop-Unless ($LASTEXITCODE -eq 0) "the build failed: see $build.log"
  Copy-Item -ErrorAction Stop "$build\Release\bloodcast-ears.exe" "$Out\$($variant.name)"
}
$ErrorActionPreference = "Stop"
Write-Output "built the speech helper in $Out"

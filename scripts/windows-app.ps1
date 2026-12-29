param([string]$Out = "dist\windows", [string]$Commit = "", [string]$Feed = "", [uint64]$Build = 0)
$ErrorActionPreference = "Stop"
Set-Location (Join-Path $PSScriptRoot "..")
Add-Type -AssemblyName System.Drawing
Add-Type @"
using System;
using System.Runtime.InteropServices;
public static class Resources {
  [DllImport("kernel32.dll", CharSet = CharSet.Unicode, SetLastError = true)] public static extern IntPtr BeginUpdateResourceW(string file, bool deleteOthers);
  [DllImport("kernel32.dll", SetLastError = true)] public static extern bool UpdateResourceW(IntPtr update, IntPtr type, IntPtr name, ushort language, byte[] data, uint size);
  [DllImport("kernel32.dll", SetLastError = true)] public static extern bool EndUpdateResourceW(IntPtr update, bool discard);
}
"@

function Stop-Unless($ok, $what) { if (-not $ok) { throw "windows-app: $what" } }

function Get-IconImage($source, [int]$side) {
  $margin = [int]($source.Width * 0.09765625)
  $inner = New-Object Drawing.Rectangle $margin, $margin, ($source.Width - 2 * $margin), ($source.Height - 2 * $margin)
  $image = New-Object Drawing.Bitmap $side, $side
  $canvas = [Drawing.Graphics]::FromImage($image)
  $canvas.InterpolationMode = "HighQualityBicubic"
  $canvas.PixelOffsetMode = "HighQuality"
  $canvas.DrawImage($source, (New-Object Drawing.Rectangle 0, 0, $side, $side), $inner, "Pixel")
  $canvas.Dispose()
  $bytes = New-Object IO.MemoryStream
  $image.Save($bytes, [Drawing.Imaging.ImageFormat]::Png)
  $image.Dispose()
  , $bytes.ToArray()
}

function Set-AppIcon($program, $picture) {
  $iconType = [IntPtr]3; $groupType = [IntPtr]14; $neutral = [uint16]0
  $source = [Drawing.Bitmap]::FromFile((Resolve-Path $picture))
  $sides = 16, 20, 24, 32, 40, 48, 64, 128, 256
  $group = New-Object IO.MemoryStream
  $list = New-Object IO.BinaryWriter $group
  $list.Write([uint16]0); $list.Write([uint16]1); $list.Write([uint16]$sides.Count)
  $update = [Resources]::BeginUpdateResourceW($program, $false)
  Stop-Unless ($update -ne [IntPtr]::Zero) "could not open $program"
  for ($i = 0; $i -lt $sides.Count; $i++) {
    $data = Get-IconImage $source $sides[$i]
    Stop-Unless ([Resources]::UpdateResourceW($update, $iconType, [IntPtr]($i + 1), $neutral, $data, $data.Length)) "could not add an icon"
    $byteSide = [byte]($sides[$i] % 256)
    $list.Write($byteSide); $list.Write($byteSide); $list.Write([byte]0); $list.Write([byte]0)
    $list.Write([uint16]1); $list.Write([uint16]32); $list.Write([uint32]$data.Length); $list.Write([uint16]($i + 1))
  }
  $listed = $group.ToArray()
  Stop-Unless ([Resources]::UpdateResourceW($update, $groupType, [IntPtr]1, $neutral, $listed, $listed.Length)) "could not list the icons"
  Stop-Unless ([Resources]::EndUpdateResourceW($update, $false)) "could not save the icons"
  $source.Dispose()
}

# A terminal does not wait for a program with windows, nor learn how it ended, and PowerShell cannot send what it says to a
# file. This is the same program marked as one of the console.
function Copy-ForTerminals($program, $copy) {
  $windows = 2; $console = 3
  $bytes = [IO.File]::ReadAllBytes($program)
  $subsystem = [BitConverter]::ToInt32($bytes, 0x3C) + 24 + 68
  Stop-Unless ([BitConverter]::ToUInt16($bytes, $subsystem) -eq $windows) "Bloodcast.exe is not a program with windows"
  $bytes[$subsystem] = $console
  [IO.File]::WriteAllBytes($copy, $bytes)
}

function Get-Runtime {
  # Build Tools live under the 32-bit folder and the whole Visual Studio under the other.
  $studios = "${env:ProgramFiles(x86)}\Microsoft Visual Studio", "$env:ProgramFiles\Microsoft Visual Studio"
  $found = Get-ChildItem ($studios | ForEach-Object { "$_\*\*\VC\Redist\MSVC\*\x64\Microsoft.VC*.CRT\vcruntime140.dll" }) -ErrorAction SilentlyContinue |
    Sort-Object { [version]$_.VersionInfo.FileVersionRaw } | Select-Object -Last 1
  Stop-Unless $found "the Visual C++ runtime is not in $($studios -join ' nor in ')"
  $found.FullName
}

$version = (Select-String -Path package.blood -Pattern '^    version: "(.*)"$').Matches[0].Groups[1].Value
$app = Join-Path $Out "Bloodcast"
Remove-Item -Recurse -Force $Out -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force "$app\assets" | Out-Null

blood pkg fetch
Stop-Unless ($LASTEXITCODE -eq 0) "the packages did not arrive"
$env:BLOOD_CPU = "generic"
blood build -o "$app\Bloodcast.exe"
Stop-Unless ($LASTEXITCODE -eq 0) "the build failed"

Set-AppIcon (Resolve-Path "$app\Bloodcast.exe").Path "assets\icon.png"
$folder = (Resolve-Path $app).Path
Copy-ForTerminals "$folder\Bloodcast.exe" "$folder\bloodcast-cli.exe"
Copy-Item -Recurse assets\fonts, assets\mark.png, assets\icon.png, assets\news "$app\assets"
Copy-Item (Get-Runtime) $app
New-Item -ItemType Directory "$app\assets\shaders" | Out-Null
$baking = Start-Process "$app\Bloodcast.exe" "bake-shaders assets/shaders" -WorkingDirectory $app -WindowStyle Hidden -Wait -PassThru
Stop-Unless ($baking.ExitCode -eq 0) "the shaders were not compiled"
Copy-Item LICENSE "$app\LICENSE.txt"
Copy-Item NOTICE "$app\NOTICE.txt"
& (Join-Path $PSScriptRoot "ears.ps1") -Out $app
# What the app knows about itself: without a feed it never connects to anything.
if (-not $Build) { $Build = [uint64](Get-Date -Format "yyyyMMddHHmm") }
$release = [ordered]@{ version = $version; build = $Build; commit = $Commit; feed = $Feed } | ConvertTo-Json -Compress
[IO.File]::WriteAllText((Join-Path (Resolve-Path $app).Path "RELEASE.json"), $release)
& "$env:SystemRoot\System32\tar.exe" -a -c -f "$Out\Bloodcast-$version-windows.zip" -C $Out Bloodcast
Stop-Unless ($LASTEXITCODE -eq 0) "could not zip the app"
Write-Output "built $Out\Bloodcast-$version-windows.zip"

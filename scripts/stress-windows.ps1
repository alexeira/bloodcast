# Forces the errors of Bloodcast on Windows with invented recordings, and collects every failure instead of stopping at
# the first. Everything it writes is under $Lab, which also stands in for the home of the user. It changes the machine
# (a virtual disk, Defender, permissions), so it is for a runner that is thrown away.
param([Parameter(Mandatory = $true)][string]$App, [Parameter(Mandatory = $true)][string]$Lab, [string[]]$Only = @())
$ErrorActionPreference = "Stop"
$ProgressPreference = "SilentlyContinue"
[Console]::OutputEncoding = [Text.UTF8Encoding]::new($false)

$script:failures = [Collections.Generic.List[string]]::new()
$script:notes = [Collections.Generic.List[string]]::new()
$out = "$Lab\out"
Remove-Item -Recurse -Force $Lab -ErrorAction SilentlyContinue
New-Item -ItemType Directory -Force $out, "$Lab\home\AppData\Roaming", "$Lab\home\AppData\Local", "$Lab\home\Videos\Bloodcast", "$Lab\fix", "$Lab\work" | Out-Null
$Cli = (Resolve-Path "$App\bloodcast-cli.exe").Path
$Gui = (Resolve-Path "$App\Bloodcast.exe").Path

function Log($text) { Add-Content -LiteralPath "$out\log.txt" -Value $text -Encoding utf8 }
function Fail($what) { $script:failures.Add($what); Write-Host "FAIL $what"; Log "FAIL $what" }
function Note($what) { $script:notes.Add($what); Write-Host "note $what"; Log "note $what" }
function Cut-Text($text, $most = 700) { $t = "$text".Trim(); if ($t.Length -gt $most) { $t.Substring(0, $most) + "..." } else { $t } }

function Start-Tool([string[]]$Words, [byte[]]$Stdin = $null, [string]$Dir = "$Lab\work", [string]$Program = $Cli, [switch]$KeepInput) {
  $info = [Diagnostics.ProcessStartInfo]::new($Program)
  foreach ($w in $Words) { $info.ArgumentList.Add($w) }
  $info.WorkingDirectory = $Dir
  $info.UseShellExecute = $false
  $info.RedirectStandardInput = $true
  $info.RedirectStandardOutput = $true
  $info.RedirectStandardError = $true
  $info.StandardOutputEncoding = [Text.UTF8Encoding]::new($false)
  $info.StandardErrorEncoding = [Text.UTF8Encoding]::new($false)
  $p = [Diagnostics.Process]::Start($info)
  $run = @{ p = $p; words = $Words; began = [Diagnostics.Stopwatch]::StartNew() }
  if (-not $KeepInput) {
    $run.out = $p.StandardOutput.ReadToEndAsync()
    $run.err = $p.StandardError.ReadToEndAsync()
    if ($Stdin) { try { $p.StandardInput.BaseStream.Write($Stdin, 0, $Stdin.Length) } catch {} }
    try { $p.StandardInput.Close() } catch {}
  }
  $run
}

function Wait-Tool($run, [int]$Seconds = 90) {
  $hung = -not $run.p.WaitForExit($Seconds * 1000)
  if ($hung) { $run.p.Kill($true); $run.p.WaitForExit() }
  $r = @{ code = $run.p.ExitCode; out = $run.out.GetAwaiter().GetResult(); err = $run.err.GetAwaiter().GetResult(); hung = $hung; seconds = $run.began.Elapsed.TotalSeconds; words = $run.words }
  Log ("> {0}`n  exit {1}{2} in {3:n1}s`n  out: {4}`n  err: {5}" -f (Cut-Text ($run.words -join " | ") 400), $r.code, $(if ($hung) { " HUNG" }), $r.seconds, (Cut-Text $r.out), (Cut-Text $r.err))
  $r
}

function Invoke-Cli([string[]]$Words, [byte[]]$Stdin = $null, [int]$Seconds = 90, [string]$Dir = "$Lab\work") {
  Wait-Tool (Start-Tool $Words -Stdin $Stdin -Dir $Dir) $Seconds
}

# A refusal is an answer: exit 1 with its words. Anything else than 0 or 1, a hang or a trap is a failure.
function Expect($case, $r, [ValidateSet("ok", "no", "any")]$want = "any") {
  $said = Cut-Text "$($r.err) $($r.out)" 300
  if ($r.hung) { Fail "$case`: hung for $([int]$r.seconds) s"; return $false }
  if ($r.code -ne 0 -and $r.code -ne 1) { Fail ("$case`: crashed with 0x{0:X8}: {1}" -f $r.code, $said); return $false }
  if ($r.code -eq 1 -and -not $r.err.Trim()) { Fail "$case`: refused without saying why"; return $false }
  if ($want -eq "ok" -and $r.code -ne 0) { Fail "$case`: did not work: $said"; return $false }
  if ($want -eq "no" -and $r.code -eq 0) { Fail "$case`: was not refused: $said"; return $false }
  $true
}

function Get-Prints($dir) {
  $seen = @{}
  Get-ChildItem -LiteralPath $dir -Recurse -File -Force | Where-Object { $_.Name -ne ".lock" } | ForEach-Object { $seen[$_.FullName.Substring($dir.Length)] = (Get-FileHash -LiteralPath $_.FullName).Hash }
  $seen
}
function Expect-Same($case, $before, $dir) {
  $after = Get-Prints $dir
  $changed = @($before.Keys | Where-Object { $after[$_] -ne $before[$_] }) + @($after.Keys | Where-Object { -not $before.ContainsKey($_) })
  if ($changed) { Fail "$case`: files changed in the recording: $($changed -join ', ')" }
}
function Expect-NoParts($case, $folder) {
  $left = @(Get-ChildItem -LiteralPath $folder -Force -Recurse -ErrorAction SilentlyContinue | Where-Object { $_.Name -match '\.part$|\.tmp|^\.tmp|~$' })
  if ($left) { Fail "$case`: left behind: $(($left | ForEach-Object Name) -join ', ')"; $left | Remove-Item -Force -ErrorAction SilentlyContinue }
}

function Phase($name, [scriptblock]$body) {
  if ($Only -and $name -notin $Only) { return }
  Write-Host "=== $name ($([int]$script:clock.Elapsed.TotalSeconds) s)"
  Log "=== $name"
  try { & $body } catch { Fail "$name`: the harness stopped: $_ at $($_.InvocationInfo.ScriptLineNumber)" }
}
$script:clock = [Diagnostics.Stopwatch]::StartNew()

Phase "probe" {
  $features = try { (Get-WindowsFeature Server-Media-Foundation).InstallState } catch { "unknown" }
  Write-Host "os: $([Environment]::OSVersion.Version); Media Foundation: $features; mfplat: $(Test-Path "$env:SystemRoot\System32\mfplat.dll")"
  Write-Host "gpu: $((Get-CimInstance Win32_VideoController | ForEach-Object Name) -join ', ')"
  Write-Host "long paths: $((Get-ItemProperty HKLM:\SYSTEM\CurrentControlSet\Control\FileSystem).LongPathsEnabled); code page: $(chcp.com)"
  Write-Host "drives: $((Get-PSDrive -PSProvider FileSystem | ForEach-Object { "$($_.Name)=$([int]($_.Free / 1GB))GB" }) -join ' ')"
  try { $d = Get-MpComputerStatus; Write-Host "defender: enabled=$($d.AntivirusEnabled) realtime=$($d.RealTimeProtectionEnabled)" } catch { Write-Host "defender: not there" }
  Write-Host "ffmpeg: $((Get-Command ffmpeg -ErrorAction SilentlyContinue).Source)"
}

if (-not (Get-Command ffmpeg -ErrorAction SilentlyContinue)) { choco install ffmpeg -y --no-progress | Out-Null; $env:Path += ";$env:ProgramData\chocolatey\bin" }
$env:APPDATA = "$Lab\home\AppData\Roaming"
$env:LOCALAPPDATA = "$Lab\home\AppData\Local"
$env:USERPROFILE = "$Lab\home"

function New-Media([string[]]$words) { & ffmpeg -hide_banner -loglevel error -y @words; if ($LASTEXITCODE -ne 0) { throw "ffmpeg $words" } }
$fix = "$Lab\fix"
New-Media "-f", "lavfi", "-i", "testsrc2=size=640x360:rate=30:duration=3", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-g", "30", "$fix\screen.mp4"
New-Media "-f", "lavfi", "-i", "sine=frequency=440:duration=3", "-c:a", "aac", "-ar", "48000", "$fix\mic.m4a"
New-Media "-f", "lavfi", "-i", "testsrc2=size=640x360:rate=30:duration=40", "-c:v", "libx264", "-pix_fmt", "yuv420p", "-g", "30", "$fix\long.mp4"
New-Media "-f", "lavfi", "-i", "testsrc2=size=64x64", "-frames:v", "1", "$fix\picture.png"

function New-Project($seconds = 3.0) {
  [ordered]@{
    version = 1
    take = [ordered]@{ name = "Stress"; w = 640; h = 360; scale = 1.0; duration = $seconds; frames = [int]($seconds * 30); dropped = 0
      samples = @(@{ t = 0.2; x = 0.2; y = 0.3 }, @{ t = 1.5; x = 0.7; y = 0.6 }); clicks = @(@{ t = 1.0; x = 0.5; y = 0.5 }); cursors = @(); looks = @() }
    zooms = @(); from = 0.0; to = $seconds
    tracks = @(@{ kind = "Microphone"; file = "mic.m4a"; offset = 0.0; enabled = $true; gain = 1.0 })
  }
}
function Write-Json($path, $value) { [IO.File]::WriteAllText($path, (ConvertTo-Json $value -Depth 20 -Compress)) }
function New-Cast($dir, $project = $null, $movie = "screen.mp4", $seconds = 3.0) {
  if (-not $project) { $project = New-Project $seconds }
  [IO.Directory]::CreateDirectory($dir) | Out-Null
  [IO.File]::Copy("$fix\$movie", "$dir\screen.mp4", $true)
  [IO.File]::Copy("$fix\mic.m4a", "$dir\mic.m4a", $true)
  Write-Json "$dir\cast.json" $project
}
function Bytes($text) { , [Text.UTF8Encoding]::new($false).GetBytes($text) }
function Edit-Cast($dir, $edits, [int]$Seconds = 60) {
  Invoke-Cli "edit_recording", "--json", "-" -Stdin (Bytes (ConvertTo-Json @{ recording = $dir; edits = @($edits) } -Depth 20 -Compress)) -Seconds $Seconds
}
function Get-Project($dir) { Get-Content -LiteralPath "$dir\cast.json" -Raw | ConvertFrom-Json }
function Export($dir, $file, [int]$Seconds = 90) { Invoke-Cli "export", $dir, $file, "240", "h264", "30fps" -Seconds $Seconds }
function Probe-Video($file) { & ffprobe -v error -select_streams v:0 -show_entries "stream=width,height,nb_frames" -of csv=p=0 $file }

Phase "basic" {
  $d = "$Lab\work\basic.cast"; New-Cast $d
  $before = Get-Prints $d
  $r = Invoke-Cli "frame", $d, "1.2", "$Lab\work\basic.png", "360"
  if (Expect "frame" $r ok) { Copy-Item "$Lab\work\basic.png" "$out\frame-basic.png" }
  $r = Export $d "$Lab\work\basic.mp4"
  if (Expect "export h264" $r ok) { Write-Host "export: $(Cut-Text $r.out) / $(Probe-Video "$Lab\work\basic.mp4")" }
  $r = Invoke-Cli "export", $d, "$Lab\work\basic-hevc.mp4", "240", "30fps"
  Expect "export hevc" $r | Out-Null
  Note "export hevc: exit $($r.code) $(Cut-Text "$($r.err) $($r.out)" 200)"
  Expect "list_recordings" (Invoke-Cli "list_recordings") ok | Out-Null
  Expect "get_recording" (Invoke-Cli "get_recording", $d) ok | Out-Null
  Expect "preview_frame" (Invoke-Cli "preview_frame", $d, "--at", "1") ok | Out-Null
  $r = Invoke-Cli "render_video", $d, "--size", "720", "--fps", "30", "--codec", "H264"
  if (Expect "render_video" $r ok) { if (-not (Test-Path "$Lab\work\basic 720p.mp4")) { Fail "render_video: no file beside the recording: $(Cut-Text $r.out)" } }
  Expect "render_video over its earlier render" (Invoke-Cli "render_video", $d, "--size", "720", "--fps", "30", "--codec", "H264") ok | Out-Null
  Expect "render_video gif" (Invoke-Cli "render_video", $d, "--size", "480", "--codec", "Gif") ok | Out-Null
  Expect-Same "basic" $before $d
  Expect-NoParts "basic" "$Lab\work"
}

Phase "damaged" {
  $movie = [IO.File]::ReadAllBytes("$fix\screen.mp4")
  $sound = [IO.File]::ReadAllBytes("$fix\mic.m4a")
  $noise = [byte[]]::new(20000); [Random]::new(7).NextBytes($noise)
  $half = { param($b) , [byte[]]$b[0..([int]($b.Length / 2))] }
  $json = [IO.File]::ReadAllText("$fix\..\work\basic.cast\cast.json")
  $deep = '{"version":1,"take":' + ("[" * 200000) + ("]" * 200000) + '}'
  $cases = [ordered]@{
    "movie missing" = @("screen.mp4", $null); "movie empty" = @("screen.mp4", [byte[]]::new(0)); "movie cut in half" = @("screen.mp4", (& $half $movie))
    "movie cut to its head" = @("screen.mp4", [byte[]]$movie[0..99]); "movie random" = @("screen.mp4", $noise)
    "sound missing" = @("mic.m4a", $null); "sound empty" = @("mic.m4a", [byte[]]::new(0)); "sound cut" = @("mic.m4a", (& $half $sound)); "sound random" = @("mic.m4a", $noise)
    "cast missing" = @("cast.json", $null); "cast empty" = @("cast.json", [byte[]]::new(0)); "cast cut" = @("cast.json", (& $half (Bytes $json))); "cast binary" = @("cast.json", $noise)
    "cast deeply nested" = @("cast.json", (Bytes $deep)); "cast with a BOM" = @("cast.json", [byte[]](@(0xEF, 0xBB, 0xBF) + (Bytes $json))); "cast in UTF-16" = @("cast.json", ([Text.Encoding]::Unicode.GetPreamble() + [Text.Encoding]::Unicode.GetBytes($json)))
    "cast from a newer version" = @("cast.json", (Bytes ($json -replace '"version":1', '"version":9')))
    "cast a folder" = @("cast.json", "folder"); "movie a folder" = @("screen.mp4", "folder")
  }
  foreach ($name in $cases.Keys) {
    $file, $content = $cases[$name]
    $d = "$Lab\work\damaged\$($name -replace ' ', '-').cast"; New-Cast $d
    Remove-Item -LiteralPath "$d\$file"
    if ($content -is [string]) { New-Item -ItemType Directory "$d\$file" | Out-Null } elseif ($null -ne $content) { [IO.File]::WriteAllBytes("$d\$file", [byte[]]$content) }
    $before = Get-Prints $d
    $png = "$d.png"; $mp4 = "$d.mp4"
    $r = Invoke-Cli "frame", $d, "1.2", $png, "240" -Seconds 45
    Expect "$name, frame" $r | Out-Null
    if ($r.code -ne 0 -and (Test-Path $png)) { Fail "$name, frame: failed and left a picture" }
    $r = Export $d $mp4 45
    Expect "$name, export" $r | Out-Null
    if ($r.code -ne 0 -and (Test-Path $mp4)) { Fail "$name, export: failed and left a video of $((Get-Item $mp4).Length) bytes" }
    if ($r.code -eq 0) { Note "$name, export worked: $(Probe-Video $mp4)" } else { Note "$name, export said: $(Cut-Text $r.err 160)" }
    Expect "$name, get_recording" (Invoke-Cli "get_recording", $d -Seconds 30) | Out-Null
    Expect-Same $name $before $d
  }
  Expect "list_recordings beside damaged ones" (Invoke-Cli "list_recordings") ok | Out-Null
  Expect-NoParts "damaged" "$Lab\work\damaged"
}

Phase "absurd" {
  $cases = [ordered]@{
    "no size" = { $p.take.w = 0; $p.take.h = 0 }; "huge size" = { $p.take.w = 4000000000; $p.take.h = 4000000000 }; "odd size" = { $p.take.w = 1; $p.take.h = 1 }
    "another size than the movie" = { $p.take.w = 3840; $p.take.h = 2160 }; "no scale" = { $p.take.scale = 0 }; "negative scale" = { $p.take.scale = -1e308 }
    "no length" = { $p.take.duration = 0; $p.to = 0 }; "negative length" = { $p.take.duration = -5; $p.to = -5 }; "ends before it starts" = { $p.from = 2.5; $p.to = 0.5 }
    "zoom of zero" = { $p.zooms = @(@{ start = 0.5; end = 2; scale = 0; manual = $true; x = 0.5; y = 0.5 }) }
    "huge zoom" = { $p.zooms = @(@{ start = 2; end = 0.5; scale = 1e300; manual = $true; x = 1e300; y = -1e300 }) }
    "crop of nothing" = { $p.crop = @{ x = 0; y = 0; w = 0; h = 0 } }; "crop outside" = { $p.crop = @{ x = 5; y = -5; w = 100; h = -1 } }
    "pace of zero" = { $p.paces = @(@{ start = 0; end = 3; rate = 0 }) }; "negative pace" = { $p.paces = @(@{ start = 0; end = 3; rate = -2 }) }; "tiny pace" = { $p.paces = @(@{ start = 0; end = 3; rate = 1e-12 }) }
    "huge look" = { $p.look = @{ padding = 1e9; radius = -1e9; shadow = 1e300; cursor = 1e9; blur = 1e9; camera_speed = 0; pointer_smoothing = -1; background = 4000000000 } }
    "huge gain and offset" = { $p.tracks[0].gain = 1e308; $p.tracks[0].offset = -1e18 }
    "sound outside the folder" = { $p.tracks[0].file = "..\..\nowhere.m4a" }
    "samples out of order" = { $p.take.samples = @(@{ t = 1e300; x = 1e300; y = -1e300 }, @{ t = -1e300; x = 0; y = 0 }) }
    "enormous text" = { $p.texts = @(@{ words = ("palabra " * 20000); start = 0; end = 3 }) }
    "emoji text" = { $p.texts = @(@{ words = "a`u{1F600}`u{200D}`u{1F4BB} e`u{301} `u{5E9}`u{5DC}`u{5D5}`u{5DD} `u{FDFD}`n`nx"; start = 0; end = 3 }) }
  }
  foreach ($name in $cases.Keys) {
    $p = New-Project; . $cases[$name]
    $d = "$Lab\work\absurd\$($name -replace ' ', '-').cast"; New-Cast $d $p
    $before = Get-Prints $d
    $r = Invoke-Cli "frame", $d, "1.2", "$d.png", "240" -Seconds 45
    Expect "$name, frame" $r | Out-Null
    if ($name -eq "emoji text" -and $r.code -eq 0) { Copy-Item "$d.png" "$out\frame-emoji.png" }
    $r = Export $d "$d.mp4" 60
    Expect "$name, export" $r | Out-Null
    if ($r.code -ne 0 -and (Test-Path "$d.mp4")) { Fail "$name, export: failed and left a video" }
    Note "$name, export: $($r.code) $(Cut-Text "$($r.err) $($r.out)" 140)"
    Expect "$name, get_recording" (Invoke-Cli "get_recording", $d -Seconds 30) | Out-Null
    Expect-Same $name $before $d
  }
  $d = "$Lab\work\absurd\another-size-than-the-movie.cast"
  Expect "a movie smaller than cast.json says, frame" (Invoke-Cli "frame", $d, "1", "$d-2.png", "240" -Seconds 45) no | Out-Null
  Expect "a movie smaller than cast.json says, export" (Export $d "$d-2.mp4" 45) no | Out-Null
  $d = "$Lab\work\basic.cast"
  foreach ($words in @(@("frame", $d, "-5", "x.png", "240"), @("frame", $d, "1e300", "x.png", "240"), @("frame", $d, "1", "x.png", "0"), @("frame", $d, "1", "x.png", "999999999"),
      @("export", $d, "x.mp4", "0", "h264"), @("export", $d, "x.mp4", "100000", "h264"), @("frame", $d, "NaN", "x.png", "240"), @("preview_frame", $d, "--at", "1e300"), @("preview_frame", $d, "--at", "1", "--size", "99999"))) {
    Expect "$($words[0]) $($words[2..9] -join ' ')" (Invoke-Cli $words -Seconds 60) | Out-Null
  }
}

Phase "hostile" {
  $d = "$Lab\work\hostile.cast"; New-Cast $d
  $before = Get-Prints $d
  $bad = @(
    '[]', '[{}]', '[{"op":"nothing"}]', '[{"op":"cut","start":"a","end":1}]', '[{"op":"cut","start":2,"end":1}]', '[{"op":"cut","start":-1e308,"end":1e308}]',
    '[{"op":"cut","start":0,"end":3}]', '[{"op":"trim","from":50}]', '[{"op":"speed","start":0,"end":1,"rate":0}]', '[{"op":"speed","start":0,"end":1,"rate":1e9}]',
    '[{"op":"add_zoom","start":0,"end":2,"scale":99}]', '[{"op":"change_zoom","index":18446744073709551615}]', '[{"op":"remove_text","index":-1}]',
    '[{"op":"add_text","words":"","start":0,"end":1}]', '[{"op":"add_text","words":"a","start":0,"end":1,"style":{"color":"#ZZZZZZ"}}]',
    '[{"op":"add_text","words":"a","start":0,"end":1,"style":{"color":"#\u00e9\u00e9\u00e9"}}]', '[{"op":"add_text","words":"a","start":0,"end":1,"style":{"size":1e9}}]',
    '[{"op":"crop","width":0,"height":0}]', '[{"op":"crop","x":2}]', '[{"op":"look","background":99}]', '[{"op":"look","splash_color":"red"}]',
    '[{"op":"track","kind":"Camera"}]', '[{"op":"cut_words","from":5,"to":1}]', '[{"op":"remove_silences","min":-1}]', '[{"op":"apply_style","name":"none such"}]',
    '[{"op":"backdrop_image","file":"C:\\Windows\\System32\\config\\SAM"}]', '[{"op":"backdrop_image","file":"NUL"}]', '[{"op":"backdrop_image","file":"CON"}]',
    '[{"op":"backdrop_image","file":"\\\\nowhere.invalid\\share\\a.png"}]', '[{"op":"backdrop_image","file":"C:\\Windows"}]',
    '[{"op":"add_cover","x":-5,"y":9,"start":0,"end":1}]', '[{"op":"add_text","words":"ok","start":0,"end":1},{"op":"cut","start":9,"end":8}]'
  )
  foreach ($edits in $bad) {
    $body = '{"recording":' + (ConvertTo-Json $d) + ',"edits":' + $edits + '}'
    $r = Invoke-Cli "edit_recording", "--json", "-" -Stdin (Bytes $body) -Seconds 30
    Expect "edit $edits" $r no | Out-Null
  }
  foreach ($body in @("", "{", "null", "[1]", '{"recording":5,"edits":[]}', ('{"recording":"a","edits":' + ("[" * 100000)), '{"recording":"..\\..\\x.cast","edits":[{"op":"cut","start":0,"end":1}]}')) {
    Expect "edit body $(Cut-Text $body 60)" (Invoke-Cli "edit_recording", "--json", "-" -Stdin (Bytes $body) -Seconds 30) no | Out-Null
  }
  foreach ($named in @("CON", "NUL", "..", ".", "C:\", "\\?\", "a.cast", "$d\cast.json", "*.cast", "a<b>.cast", ("x" * 5000))) {
    Expect "get_recording $(Cut-Text $named 40)" (Invoke-Cli "get_recording", $named -Seconds 30) no | Out-Null
  }
  Expect-Same "hostile edits" $before $d
}

Phase "twelve" {
  $d = "$Lab\work\twelve.cast"; New-Cast $d
  $runs = 1..12 | ForEach-Object {
    $body = '{"recording":' + (ConvertTo-Json $d) + ',"edits":[{"op":"add_text","words":"t' + $_ + '","start":0,"end":1}]}'
    Start-Tool "edit_recording", "--json", "-" -Stdin (Bytes $body)
  }
  $worked = 0
  foreach ($run in $runs) { $r = Wait-Tool $run; Expect "12 edits at once" $r | Out-Null; if ($r.code -eq 0) { $worked++ } else { Note "12 edits, one refused: $(Cut-Text $r.err 200)" } }
  $texts = @((Get-Project $d).texts).Count
  if ($texts -ne $worked) { Fail "12 edits at once: $worked said they worked and $texts texts are there" }
  if ($worked -ne 12) { Fail "12 edits at once: only $worked of 12 worked" }
  Expect-NoParts "12 edits" $d
}

Phase "outputs" {
  $d = "$Lab\work\outputs.cast"; New-Cast $d
  New-Item -ItemType Directory -Force "$Lab\work\adir.mp4", "$Lab\work\ro" | Out-Null
  & icacls "$Lab\work\ro" /deny "$($env:USERNAME):(OI)(CI)(WD,AD)" | Out-Null
  $before = Get-Prints $d
  $places = [ordered]@{
    "a missing folder" = "$Lab\work\missing\a.mp4"; "a read only folder" = "$Lab\work\ro\a.mp4"; "a folder" = "$Lab\work\adir.mp4"
    "a missing drive" = "Q:\a.mp4"; "a missing share" = "\\localhost\nothing$\a.mp4"
  }
  foreach ($name in $places.Keys) {
    Expect "export to $name" (Export $d $places[$name]) no | Out-Null
    Expect "frame to $name" (Invoke-Cli "frame", $d, "1", ($places[$name] -replace 'mp4$', 'png'), "240") | Out-Null
    Expect "render_video to $name" (Invoke-Cli "render_video", $d, "--size", "720", "--fps", "30", "--codec", "H264", "--output", $places[$name]) no | Out-Null
    Expect-NoParts "output to $name" "$Lab\work"
  }
  & icacls "$Lab\work\ro" /remove:d "$($env:USERNAME)" | Out-Null
  Expect-Same "outputs elsewhere" $before $d
  $originals = [ordered]@{ "the movie" = "$d\screen.mp4"; "the movie in other letters" = "$($d.ToUpper())\SCREEN.MP4"; "the movie by another way" = "$d\..\outputs.cast\.\screen.mp4"
    "the sound" = "$d\mic.m4a"; "cast.json" = "$d\cast.json" }
  foreach ($name in $originals.Keys) {
    foreach ($kind in "export", "frame") {
      New-Cast $d
      $before = Get-Prints $d
      $r = if ($kind -eq "export") { Export $d $originals[$name] } else { Invoke-Cli "frame", $d, "1", $originals[$name], "240" }
      Expect "$kind over $name" $r no | Out-Null
      Expect-Same "$kind over $name" $before $d
    }
  }
  New-Cast $d
  $before = Get-Prints $d
  Expect "render_video over the movie" (Invoke-Cli "render_video", $d, "--output", "$d\screen.mp4") no | Out-Null
  Expect "render_video over cast.json in other letters" (Invoke-Cli "render_video", $d, "--output", "$d\CAST.JSON") no | Out-Null
  Expect "save_subtitles to nowhere" (Invoke-Cli "save_subtitles", $d, "--output", "$Lab\work\missing\a.srt") no | Out-Null
  Expect-Same "render over originals" $before $d
}

Phase "paths" {
  $names = [ordered]@{
    "spaces" = "with  two spaces & (parens) 100% #1 ;, = !.cast"; "accents" = "canci`u{F3}n `u{F1}and`u{FA} `u{4E2D}`u{6587}.cast"; "emoji" = "party `u{1F389}`u{1F469}`u{200D}`u{1F4BB}.cast"
    "quotes" = "it's [a] {b} ^ ~ ``.cast"
  }
  foreach ($kind in $names.Keys) {
    $d = "$Lab\work\paths\$($names[$kind])"; New-Cast $d
    Expect "$kind, get_recording" (Invoke-Cli "get_recording", $d) ok | Out-Null
    Expect "$kind, edit" (Edit-Cast $d @{ op = "trim"; from = 0.5 }) ok | Out-Null
    Expect "$kind, frame" (Invoke-Cli "frame", $d, "1", "$d.png", "240") ok | Out-Null
    Expect "$kind, export" (Export $d "$d.mp4") ok | Out-Null
    $r = Invoke-Cli "render_video", $d, "--size", "720", "--fps", "30", "--codec", "H264"
    if (Expect "$kind, render_video" $r ok) {
      $want = $d.Substring(0, $d.Length - 5) + " 720p.mp4"
      if (-not (Test-Path -LiteralPath $want)) { Fail "$kind, render_video: not beside the recording: $(Cut-Text $r.out)" }
      elseif ($r.out -notmatch [regex]::Escape((Split-Path $want -Leaf))) { Note "$kind, render_video says: $(Cut-Text $r.out)" }
    }
  }
  $d = "$Lab\work\paths\forms.cast"; New-Cast $d
  $drive = $d.Substring(0, 1)
  $forms = [ordered]@{
    "slashes forward" = $d.Replace('\', '/'); "slashes mixed" = $d.Replace('\work\', '/work\').Replace('\paths\', '\paths/'); "a backslash at the end" = "$d\"; "two backslashes at the end" = "$d\\"; "a slash at the end" = "$d/"
    "\\?\" = "\\?\$d"; "UNC forward" = "//$env:COMPUTERNAME/$drive`$$($d.Substring(2).Replace('\', '/'))"; "UNC" = "\\$env:COMPUTERNAME\$drive`$$($d.Substring(2))"; "\\?\UNC" = "\\?\UNC\$env:COMPUTERNAME\$drive`$$($d.Substring(2))"; "relative" = "paths\forms.cast"; "relative with .\" = ".\paths\forms.cast"
  }
  foreach ($kind in $forms.Keys) {
    $at = $forms[$kind]
    Get-ChildItem "$Lab\work\paths\forms*p.mp4" | Remove-Item
    Expect "$kind, get_recording" (Invoke-Cli "get_recording", $at) ok | Out-Null
    Expect "$kind, edit" (Edit-Cast $at @{ op = "trim"; from = 0.25 }) ok | Out-Null
    $png = "$($at.TrimEnd('\', '/')).png"
    Expect "$kind, frame" (Invoke-Cli "frame", $at, "1", $png, "240") ok | Out-Null
    $r = Invoke-Cli "render_video", $at, "--size", "720", "--fps", "30", "--codec", "H264"
    if (Expect "$kind, render_video" $r ok) {
      if (-not (Test-Path -LiteralPath "$Lab\work\paths\forms 720p.mp4")) {
        Fail "$kind, render_video: not beside the recording but: $((Get-ChildItem "$Lab\work\paths" -Recurse -Filter '*p.mp4' | ForEach-Object { $_.FullName.Substring($Lab.Length) }) -join ', ') and says $(Cut-Text $r.out 300)"
        Get-ChildItem "$Lab\work\paths" -Recurse -Filter '*p.mp4' | Remove-Item -ErrorAction SilentlyContinue
      }
    }
    Expect-NoParts "$kind" "$Lab\work\paths"
  }
  $deep = "$Lab\work\deep"
  while ($deep.Length -lt 290) { $deep = "$deep\a folder with a long name" }
  $d = "$deep\long.cast"
  [IO.Directory]::CreateDirectory("\\?\$deep") | Out-Null
  New-Cast "\\?\$d"
  foreach ($at in $d, "\\?\$d") {
    $kind = if ($at.StartsWith("\\?\")) { "over 260 with \\?\" } else { "over 260" }
    Expect "$kind, get_recording" (Invoke-Cli "get_recording", $at) ok | Out-Null
    Expect "$kind, edit" (Edit-Cast $at @{ op = "trim"; from = 0.25 }) ok | Out-Null
    Expect "$kind, frame" (Invoke-Cli "frame", $at, "1", "$at.png", "240") ok | Out-Null
    Expect "$kind, export" (Export $at "$at.mp4") ok | Out-Null
    Expect "$kind, render_video" (Invoke-Cli "render_video", $at, "--size", "720", "--fps", "30", "--codec", "H264") ok | Out-Null
  }
  $d = "$Lab\work\reserved\r.cast"; New-Cast $d
  foreach ($name in "CON", "NUL", "AUX", "COM1", "con.mp4", "NUL.mp4", "a.mp4.", "a.mp4 ", "a:stream.mp4", "a?.mp4", "a|b.mp4", "LPT1.cast.mp4") {
    $file = "$Lab\work\reserved\$name"
    Expect "export to the name '$name'" (Export $d $file 60) | Out-Null
    Expect "frame to the name '$name'" (Invoke-Cli "frame", $d, "1", ($file -replace 'mp4', 'png'), "240" -Seconds 45) | Out-Null
  }
  foreach ($name in "CON.mp4", "NUL.mp4", "a:b.mp4", "trailing .mp4") {
    $r = Invoke-Cli "render_video", $d, "--size", "720", "--fps", "30", "--codec", "H264", "--output", "$Lab\work\reserved\$name"
    Expect "render_video to the name '$name'" $r | Out-Null
    if ($r.code -eq 0 -and -not (Test-Path -LiteralPath "\\?\$Lab\work\reserved\$name" -PathType Leaf)) { Fail "render_video to '$name': says it worked and there is no such file" }
    Note "render_video to '$name': $($r.code) $(Cut-Text "$($r.err) $($r.out)" 160)"
  }
  Note "reserved names left: $((Get-ChildItem -LiteralPath "\\?\$Lab\work\reserved" -Force | ForEach-Object { "[$($_.Name) $($_.Length)]" }) -join ' ')"
  Expect-NoParts "reserved names" "$Lab\work\reserved"
  foreach ($name in "CON.cast", "a..cast", "a .cast") {
    $d = "$Lab\work\odd\$name"
    New-Cast "\\?\$d"
    Expect "recording called '$name', get_recording" (Invoke-Cli "get_recording", $d) | Out-Null
    Expect "recording called '$name', render_video" (Invoke-Cli "render_video", $d, "--size", "720", "--fps", "30", "--codec", "H264") | Out-Null
  }
  $other = if ($Lab.StartsWith("D", "OrdinalIgnoreCase")) { "C:\stress-other" } else { "D:\stress-other" }
  if (Test-Path ($other.Substring(0, 3))) {
    $d = "$other\other.cast"; New-Cast $d
    Expect "recording on another drive, export here" (Export $d "$Lab\work\other.mp4") ok | Out-Null
    Expect "recording here, export to another drive" (Export "$Lab\work\basic.cast" "$other\basic.mp4") ok | Out-Null
    Expect "render_video on another drive" (Invoke-Cli "render_video", $d, "--size", "720", "--fps", "30", "--codec", "H264") ok | Out-Null
    Expect "drive relative" (Invoke-Cli "get_recording", "$($other.Substring(0, 2))other.cast" -Dir $other) ok | Out-Null
    Expect "rooted without a drive" (Invoke-Cli "get_recording", $d.Substring(2) -Dir $other) ok | Out-Null
  }
}

function Hold($path, $share) { [IO.File]::Open($path, "Open", "Read", $share) }

Phase "probe-unc" {
  Add-Type -Namespace Stress -Name Mf -MemberDefinition @"
[System.Runtime.InteropServices.DllImport("mfplat.dll")] public static extern int MFStartup(uint version, uint flags);
[System.Runtime.InteropServices.DllImport("mfreadwrite.dll", CharSet = System.Runtime.InteropServices.CharSet.Unicode)] public static extern int MFCreateSourceReaderFromURL(string url, System.IntPtr attributes, out System.IntPtr reader);
"@
  [Stress.Mf]::MFStartup(0x20070, 0) | Out-Null
  $d = "$Lab\work\probe.cast"; New-Cast $d
  New-SmbShare -Name stress -Path "$Lab\work" -FullAccess Everyone | Out-Null
  $drive = $d.Substring(0, 1)
  $rest = $d.Substring(2)
  foreach ($url in "$d\screen.mp4", "\\localhost\stress\probe.cast\screen.mp4", "//localhost/stress/probe.cast/screen.mp4", "\\$env:COMPUTERNAME\stress\probe.cast\screen.mp4", "\\127.0.0.1\stress\probe.cast\screen.mp4",
      "\\localhost\$drive`$$rest\screen.mp4", "\\?\UNC\localhost\stress\probe.cast\screen.mp4", "file://localhost/stress/probe.cast/screen.mp4",
      "//$env:COMPUTERNAME/stress/probe.cast/screen.mp4", "\\$env:COMPUTERNAME\stress\probe.cast/screen.mp4", "\\$env:COMPUTERNAME\$drive`$$rest\screen.mp4", "//$env:COMPUTERNAME/$drive`$$($rest.Replace('\', '/'))/screen.mp4") {
    $reader = [IntPtr]::Zero
    Write-Host ("probe {0}: 0x{1:X8}, exists {2}" -f $url, [Stress.Mf]::MFCreateSourceReaderFromURL($url, [IntPtr]::Zero, [ref]$reader), (Test-Path -LiteralPath $url))
  }
}

Phase "held" {
  $d = "$Lab\work\held\held.cast"; New-Cast $d
  $render = "render_video", $d, "--size", "720", "--fps", "30", "--codec", "H264"
  $made = "$Lab\work\held\held 720p.mp4"
  foreach ($share in "None", "Read", "ReadWrite") {
    foreach ($file in "cast.json", "screen.mp4", "mic.m4a") {
      New-Cast $d
      $before = Get-Prints $d
      $h = Hold "$d\$file" $share
      try {
        $edit = Edit-Cast $d @{ op = "trim"; from = 0.5 }
        Expect "edit while $file is held ($share)" $edit | Out-Null
        $export = Export $d "$Lab\work\held\$file-$share.mp4"
        Expect "export while $file is held ($share)" $export | Out-Null
        if ($export.code -ne 0 -and (Test-Path "$Lab\work\held\$file-$share.mp4")) { Fail "export while $file is held ($share): failed and left a video" }
        Note "$file held ($share): edit $($edit.code) $(Cut-Text $edit.err 120); export $($export.code) $(Cut-Text $export.err 120)"
      } finally { $h.Dispose() }
      if ($edit.code -ne 0) { Expect-Same "edit refused while $file is held ($share)" $before $d }
      Expect-NoParts "held $file ($share)" "$Lab\work\held"
    }
  }
  New-Cast $d
  Expect "render before holding it" (Invoke-Cli $render) ok | Out-Null
  $was = (Get-FileHash $made).Hash
  foreach ($share in "None", "Read", "ReadWrite") {
    $h = Hold $made $share
    try {
      $r = Invoke-Cli $render
      Expect "render over a video held open ($share)" $r | Out-Null
      Note "render over a video held ($share): $($r.code) $(Cut-Text "$($r.err)" 200)"
    } finally { $h.Dispose() }
    if ($r.code -ne 0 -and (Get-FileHash $made).Hash -ne $was) { Fail "render over a video held open ($share): failed and changed it" }
    if ($r.err -match "close what has it open") {
      $part = @(Get-ChildItem "$Lab\work\held" -Filter *.part)
      if ($part.Count -ne 1 -or $part[0].Length -lt 1000) { Fail "render over a video held open ($share): says the render is in a part that is not there" }
      $part | Remove-Item
    }
    Expect-NoParts "render over a video held open ($share)" "$Lab\work\held"
    $was = (Get-FileHash $made).Hash
    $h = Hold $made $share
    try {
      $r = Export $d $made
      Expect "export over a video held open ($share)" $r | Out-Null
    } finally { $h.Dispose() }
    if ($r.code -ne 0 -and (-not (Test-Path $made) -or (Get-FileHash $made).Hash -ne $was)) { Fail "export over a video held open ($share): failed and lost the earlier one" }
  }
  $h = [IO.File]::Open("$d\.lock", "OpenOrCreate", "ReadWrite", "None")
  try {
    $r = Edit-Cast $d @{ op = "trim"; from = 0.1 } 30
    Expect "edit while the lock file is held" $r | Out-Null
  } finally { $h.Dispose() }
  New-Cast $d
  foreach ($attribute in "ReadOnly", "Hidden", "System") {
    foreach ($file in "cast.json", "screen.mp4", "mic.m4a") {
      New-Cast $d
      (Get-Item -Force "$d\$file").Attributes = $attribute
      $r = Edit-Cast $d @{ op = "trim"; from = 0.5 }
      Expect "edit with $file $attribute" $r $(if ($attribute -eq "ReadOnly" -and $file -eq "cast.json") { "any" } else { "ok" }) | Out-Null
      if ($attribute -eq "ReadOnly" -and $file -eq "cast.json") { Note "edit of a read only cast.json: $($r.code) $(Cut-Text $r.err 150)" }
      Expect "export with $file $attribute" (Export $d "$Lab\work\held\attr.mp4") ok | Out-Null
      (Get-Item -Force "$d\$file").Attributes = "Normal"
      Expect-NoParts "$attribute $file" "$Lab\work\held"
    }
  }
  New-Cast $d
  Expect "render before marking it" (Invoke-Cli $render) ok | Out-Null
  foreach ($attribute in "ReadOnly", "Hidden") {
    (Get-Item -Force $made).Attributes = $attribute
    $r = Invoke-Cli $render
    Expect "render over a $attribute video" $r | Out-Null
    Note "render over a $attribute video: $($r.code) $(Cut-Text $r.err 150)"
    $r = Export $d $made
    Expect "export over a $attribute video" $r | Out-Null
    Note "export over a $attribute video: $($r.code) $(Cut-Text $r.err 150)"
    Expect-NoParts "render over a $attribute video" "$Lab\work\held"
    if (Test-Path $made) { (Get-Item -Force $made).Attributes = "Normal" }
  }
}

Phase "full" {
  $disk = "$Lab\full.vhd"
  "create vdisk file=`"$disk`" maximum=48 type=fixed`nattach vdisk`ncreate partition primary`nformat fs=ntfs quick`nassign letter=Q" | Set-Content "$Lab\disk.txt"
  diskpart /s "$Lab\disk.txt" | Out-Null
  if (-not (Test-Path "Q:\")) { Note "full disk: no virtual disk could be made"; return }
  try {
    $d = "Q:\full.cast"; New-Cast $d
    New-Cast "$Lab\work\tofull.cast"
    $free = (Get-PSDrive Q).Free
    fsutil file createnew Q:\ballast ($free - 4096) | Out-Null
    if ($LASTEXITCODE -ne 0) { fsutil file createnew Q:\ballast ($free - 65536) | Out-Null }
    for ($i = 0; $i -lt 2000; $i++) { try { [IO.File]::WriteAllBytes("Q:\crumb$i", [byte[]]::new(4096)) } catch { break } }
    for ($i = 0; $i -lt 2000; $i++) { try { [IO.File]::WriteAllBytes("Q:\tiny$i", [byte[]]::new(400)) } catch { break } }
    Write-Host "free on the full disk: $((Get-PSDrive Q).Free)"
    $before = Get-Prints $d
    $long = '{"recording":"Q:\\full.cast","edits":[{"op":"add_text","words":"' + ("w" * 400) + '","start":0,"end":1}]}'
    foreach ($i in 1..3) {
      $r = Invoke-Cli "edit_recording", "--json", "-" -Stdin (Bytes $long)
      Expect "edit on a full disk" $r | Out-Null
      Note "edit on a full disk: $($r.code) $(Cut-Text $r.err 150)"
      if ($r.code -ne 0) { Expect-Same "edit on a full disk" $before $d; break }
      $before = Get-Prints $d
    }
    Expect "export to a full disk" (Export "$Lab\work\tofull.cast" "Q:\a.mp4") no | Out-Null
    if (Test-Path Q:\a.mp4) { Fail "export to a full disk: left a video of $((Get-Item Q:\a.mp4).Length) bytes" }
    Expect "frame to a full disk" (Invoke-Cli "frame", "$Lab\work\tofull.cast", "1", "Q:\a.png", "1080") no | Out-Null
    if (Test-Path Q:\a.png) { Fail "frame to a full disk: left a picture of $((Get-Item Q:\a.png).Length) bytes" }
    Expect "render_video to a full disk" (Invoke-Cli "render_video", "$Lab\work\tofull.cast", "--size", "720", "--codec", "H264", "--output", "Q:\b.mp4") no | Out-Null
    Expect "render_video gif on a full disk" (Invoke-Cli "render_video", $d, "--size", "480", "--codec", "Gif") no | Out-Null
    if (Test-Path "Q:\b.mp4") { Fail "render_video to a full disk: left a video" }
    Expect-NoParts "full disk" "Q:\"
    Expect "get_recording on a full disk" (Invoke-Cli "get_recording", $d) ok | Out-Null
  } finally {
    Set-Content "$Lab\disk.txt" "select vdisk file=`"$disk`"`ndetach vdisk"
    diskpart /s "$Lab\disk.txt" | Out-Null
    Remove-Item $disk -ErrorAction SilentlyContinue
  }
}

function Start-Session([string[]]$words) {
  $run = Start-Tool $words -KeepInput
  $run.err = $run.p.StandardError.ReadToEndAsync()
  $run.lines = [Collections.Generic.List[string]]::new()
  $run.next = $run.p.StandardOutput.ReadLineAsync()
  $run
}
function Send($run, $text) { $b = Bytes $text; $run.p.StandardInput.BaseStream.Write($b, 0, $b.Length); $run.p.StandardInput.BaseStream.Flush() }
function Read-Answer($run, $id, $seconds = 30) {
  $until = [DateTime]::Now.AddSeconds($seconds)
  while ([DateTime]::Now -lt $until) {
    if ($run.next.Wait(100)) {
      $line = $run.next.Result
      if ($null -eq $line) { return $null }
      $run.lines.Add($line)
      $run.next = $run.p.StandardOutput.ReadLineAsync()
      try { $m = $line | ConvertFrom-Json } catch { Fail "mcp wrote what is not JSON: $(Cut-Text $line 200)"; continue }
      if ($m.id -eq $id) { return $m }
    }
  }
  $null
}
function Call($id, $tool, $arguments) { (ConvertTo-Json @{ jsonrpc = "2.0"; id = $id; method = "tools/call"; params = @{ name = $tool; arguments = $arguments } } -Depth 20 -Compress) }
function Hello($run, $end = "`n") {
  Send $run ('{"jsonrpc":"2.0","id":1,"method":"initialize","params":{"protocolVersion":"2025-06-18","capabilities":{},"clientInfo":{"name":"stress","version":"1"}}}' + $end)
  $a = Read-Answer $run 1
  Send $run ('{"jsonrpc":"2.0","method":"notifications/initialized"}' + $end)
  $a
}
function End-Session($case, $run, $seconds = 40) {
  try { $run.p.StandardInput.Close() } catch {}
  if (-not $run.p.WaitForExit($seconds * 1000)) { $run.p.Kill($true); Fail "$case`: did not end when its input closed"; return }
  if ($run.p.ExitCode -notin 0, 1) { Fail ("$case`: ended with 0x{0:X8} {1}" -f $run.p.ExitCode, (Cut-Text $run.err.Result 300)) }
  Log "session $($run.words -join ' ') ended $($run.p.ExitCode): $(Cut-Text $run.err.Result)"
}

Phase "kill" {
  $d = "$Lab\work\kill\kill.cast"; New-Cast $d -movie "long.mp4" -seconds 40.0
  $render = "render_video", $d, "--size", "720", "--fps", "30", "--codec", "H264"
  $folder = "$Lab\work\kill"
  $made = "$folder\kill 720p.mp4"
  [IO.File]::WriteAllText($made, "an earlier render")
  $before = Get-Prints $d
  foreach ($words in @($render, @("export", $d, "$folder\export.mp4", "480", "h264"))) {
    $run = Start-Tool $words
    $until = [DateTime]::Now.AddSeconds(40)
    while ([DateTime]::Now -lt $until -and -not (Get-ChildItem $folder -File | Where-Object { $_.Name -match '\.part$|^export' })) { Start-Sleep -Milliseconds 100 }
    Start-Sleep -Seconds 4
    if ($run.p.HasExited) { Note "kill: $($words[0]) ended before it could be killed" } else { $run.p.Kill($true) }
    Wait-Tool $run | Out-Null
    Note "after killing $($words[0]): $((Get-ChildItem $folder | ForEach-Object { "[$($_.Name) $($_.Length)]" }) -join ' ')"
  }
  if ((Get-Content $made -Raw) -ne "an earlier render") { Fail "a killed render changed the earlier one" }
  Expect-Same "killed render" $before $d
  Expect "render after one was killed" (Invoke-Cli $render -Seconds 180) ok | Out-Null
  Expect-NoParts "render after one was killed" $folder
  Note "after the render that followed: $((Get-ChildItem $folder | ForEach-Object Name) -join ', ')"

  $run = Start-Session "mcp"
  Hello $run | Out-Null
  Remove-Item $made
  Send $run ((Call 2 "render_video" @{ recording = $d; size = 720; fps = 30; codec = "H264" }) + "`n")
  $a = Read-Answer $run 2
  if (-not $a -or $a.result.isError) { Fail "mcp render_video: $(Cut-Text ($a | ConvertTo-Json -Depth 8) 300)" }
  Start-Sleep -Seconds 3
  Send $run ((Call 3 "render_video" @{ recording = $d; size = 1080 }) + "`n")
  $a = Read-Answer $run 3
  if (-not $a.result.isError) { Fail "mcp took a second render at once" }
  End-Session "mcp quit while rendering" $run
  if (Test-Path $made) { Note "quitting while rendering left a whole video of $((Get-Item $made).Length) bytes" }
  Expect-NoParts "mcp quit while rendering" $folder

  $run = Start-Session "mcp"
  Hello $run | Out-Null
  Send $run ((Call 2 "render_video" @{ recording = $d; size = 720; fps = 30; codec = "H264" }) + "`n")
  $a = Read-Answer $run 2
  $job = ($a.result.content[0].text | ConvertFrom-Json).job
  Start-Sleep -Seconds 3
  Send $run ((Call 3 "cancel_job" @{ job = $job }) + "`n")
  if (-not (Read-Answer $run 3 60)) { Fail "mcp cancel_job: no answer" }
  Expect-NoParts "cancelled render" $folder
  End-Session "mcp after a cancel" $run

  $run = Start-Tool $render
  Start-Sleep -Seconds 4
  Remove-Item -Recurse -Force $d -ErrorAction SilentlyContinue -ErrorVariable held
  Note "removing the recording while it renders: $(if ($held) { "refused by Windows: $(Cut-Text $held[0] 150)" } else { "removed" })"
  $r = Wait-Tool $run 180
  Expect "render while the recording is removed" $r | Out-Null
  Expect-NoParts "render while the recording is removed" $folder
}

Phase "pipes" {
  $d = "$Lab\work\pipes\`u{F1}and`u{FA} `u{1F389}.cast"; New-Cast $d
  $run = Start-Session "mcp"
  if (-not (Hello $run "`r`n")) { Fail "mcp with CRLF: no answer to initialize" }
  Send $run ((Call 2 "edit_recording" @{ recording = $d; edits = @(@{ op = "add_text"; words = "`u{F1} `u{1F600}"; start = 0; end = 1 }) }) + "`r`n")
  $a = Read-Answer $run 2
  if (-not $a -or $a.result.isError) { Fail "mcp edit with CRLF and emoji: $(Cut-Text ($a | ConvertTo-Json -Depth 8) 300)" }
  elseif (@((Get-Project $d).texts)[0].words -cne "`u{F1} `u{1F600}") { Fail "mcp edit: the emoji did not arrive whole: $(@((Get-Project $d).texts)[0].words)" }
  Send $run ((Call 3 "preview_frame" @{ recording = $d; at = 0.5; size = 240 }) + "`n")
  $a = Read-Answer $run 3 60
  $picture = $a.result.content | Where-Object type -eq "image"
  if ($picture) { [IO.File]::WriteAllBytes("$out\mcp-preview.png", [Convert]::FromBase64String($picture.data)) } else { Fail "mcp preview_frame: no picture: $(Cut-Text ($a | ConvertTo-Json -Depth 8) 300)" }
  $i = 10
  foreach ($bad in "garbage", "{`"jsonrpc`":", "[]", "`u{FEFF}{`"jsonrpc`":`"2.0`",`"id`":9,`"method`":`"ping`"}", ("x" * 5000000), "") { Send $run "$bad`n" }
  Send $run '{"jsonrpc":"2.0","id":50,"method":"ping"}'
  Send $run "`n"
  if (-not (Read-Answer $run 50)) { Fail "mcp: deaf after garbage" }
  $b = [byte[]](@(0xFF, 0xFE) + [Text.Encoding]::Unicode.GetBytes("{`"jsonrpc`":`"2.0`",`"id`":51,`"method`":`"ping`"}`r`n"))
  $run.p.StandardInput.BaseStream.Write($b, 0, $b.Length); $run.p.StandardInput.BaseStream.Flush()
  Start-Sleep 1
  Send $run "`n{`"jsonrpc`":`"2.0`",`"id`":52,`"method`":`"ping`"}`n"
  if (-not (Read-Answer $run 52)) { Fail "mcp: deaf after UTF-16" }
  End-Session "mcp" $run

  $body = '{"recording":' + (ConvertTo-Json $d) + ',"edits":[{"op":"add_text","words":"x","start":0,"end":1}]}'
  $encodings = [ordered]@{
    "UTF-8 with BOM" = [byte[]](@(0xEF, 0xBB, 0xBF) + (Bytes $body)); "UTF-16 LE with BOM" = [byte[]](@(0xFF, 0xFE) + [Text.Encoding]::Unicode.GetBytes($body))
    "UTF-16 LE" = [Text.Encoding]::Unicode.GetBytes($body); "CRLF" = (Bytes "$body`r`n")
  }
  foreach ($name in $encodings.Keys) {
    $r = Invoke-Cli "edit_recording", "--json", "-" -Stdin $encodings[$name]
    Expect "edit from $name" $r $(if ($name -in "CRLF", "UTF-8 with BOM") { "ok" } else { "any" }) | Out-Null
    Note "edit from $name`: $($r.code) $(Cut-Text $r.err 150)"
  }
  [IO.File]::WriteAllText("$Lab\work\pipes\body.json", '{"recording":' + (ConvertTo-Json $d) + ',"edits":[{"op":"add_text","words":"' + "`u{F1}`u{1F600}" + '","start":0,"end":1}]}')
  foreach ($shell in "powershell.exe", "pwsh.exe") {
    foreach ($page in 437, 65001) {
      $script = "chcp.com $page > `$null; `$OutputEncoding = [Text.Encoding]::UTF8; Get-Content -Raw -Encoding UTF8 '$Lab\work\pipes\body.json' | & '$Cli' edit_recording --json - > '$Lab\work\pipes\$page.txt'; exit `$LASTEXITCODE"
      $script | Set-Content "$Lab\work\pipes\pipe.ps1" -Encoding utf8BOM
      $r = Wait-Tool (Start-Tool "-NoProfile", "-ExecutionPolicy", "Bypass", "-File", "$Lab\work\pipes\pipe.ps1" -Program (Get-Command $shell).Source) 60
      Expect "edit piped by $shell at code page $page" $r ok | Out-Null
      $words = @((Get-Project $d).texts)[-1].words
      Note "piped by $shell at $page, the text arrived as: $words"
    }
  }
  foreach ($page in 437, 65001) {
    cmd.exe /c "chcp $page > nul && `"$Cli`" get_recording `"$d`" > `"$Lab\work\pipes\cmd$page.json`" 2> `"$Lab\work\pipes\cmd$page.err`""
    if ($LASTEXITCODE -ne 0) { Fail "output to a file at code page $page`: exit $LASTEXITCODE $(Get-Content "$Lab\work\pipes\cmd$page.err" -Raw)"; continue }
    $said = [IO.File]::ReadAllText("$Lab\work\pipes\cmd$page.json")
    if (-not $said.Contains("`u{1F600}") -or -not $said.Contains("`u{1F389}")) { Fail "output to a file at code page $page`: the emoji is not there" }
  }

  $run = Start-Session "serve", "--port", "4791"
  $note = "$env:APPDATA\Bloodcast\api.json"
  for ($i = 0; $i -lt 100 -and -not (Test-Path $note); $i++) { Start-Sleep -Milliseconds 100 }
  if (-not (Test-Path $note)) { Fail "serve: wrote no api.json"; $run.p.Kill($true); return }
  $api = Get-Content $note -Raw | ConvertFrom-Json
  $auth = @{ Authorization = "Bearer $($api.token)" }
  $answer = Invoke-WebRequest "$($api.url)/v1/tools/get_recording" -Method Post -Headers $auth -Body (Bytes (ConvertTo-Json @{ recording = $d } -Compress)) -SkipHttpErrorCheck -TimeoutSec 30
  if ($answer.StatusCode -ne 200) { Fail "serve get_recording with accents and emoji: $($answer.StatusCode) $($answer.Content)" }
  $answer = Invoke-WebRequest "$($api.url)/v1/tools/edit_recording" -Method Post -Headers $auth -Body ([Text.Encoding]::Unicode.GetBytes($body)) -SkipHttpErrorCheck -TimeoutSec 30
  if ($answer.StatusCode -ne 400) { Fail "serve with a UTF-16 body: $($answer.StatusCode)" }
  $second = Start-Tool "serve", "--port", "4791"
  $r = Wait-Tool $second 20
  Expect "a second serve on the same port" $r no | Out-Null
  if (-not (Test-Path $note)) { Fail "a second serve removed the api.json of the first" }
  $answer = Invoke-WebRequest "$($api.url)/v1/tools/get_status" -Method Post -Headers $auth -SkipHttpErrorCheck -TimeoutSec 30
  if ($answer.StatusCode -ne 200) { Fail "serve after a second one: $($answer.StatusCode)" }
  $run.p.Kill($true)
  $run.p.WaitForExit()
  $run = Start-Session "serve", "--port", "4791"
  Start-Sleep 2
  if ($run.p.HasExited) { Fail "serve again after it was killed: $(Cut-Text $run.err.Result 200)" } else { $run.p.Kill($true) }
}

Phase "tour" {
  $shots = "$Lab\work\tour"; New-Item -ItemType Directory -Force $shots | Out-Null
  $d = "$Lab\home\Videos\Bloodcast\Tour `u{F1} `u{1F389}.cast"; New-Cast $d
  $at = $shots.Replace('\', '/')
  $tours = [ordered]@{
    "bar" = @("wait 4; shot $at/bar.png")
    "menu" = @("wait 4; bar; click 575 30; wait 0.6; menu; shot $at/menu.png; click 135 140; wait 1; settings; shot $at/settings.png; bar; click 670 30; wait 1; bar; shot $at/recordings.png")
    "editor" = @("wait 5; shot $at/editor.png; click 1169 80; wait 1; shot $at/render-panel.png", $d)
    "damaged" = @("wait 4; shot $at/damaged.png", "$Lab\work\damaged\cast-binary.cast")
    "broken-movie" = @("wait 4; shot $at/broken-movie.png", "$Lab\work\damaged\movie-random.cast")
  }
  foreach ($name in $tours.Keys) {
    $words = @("tour") + $tours[$name]
    $r = Wait-Tool (Start-Tool $words) 90
    Expect "tour $name" $r | Out-Null
    Note "tour $name`: $($r.code) in $([int]$r.seconds) s $(Cut-Text "$($r.err)" 200)"
  }
  $render = "wait 5; click 1169 80; wait 1; "
  foreach ($name in "hevc", "quit", "done", "held") {
    $d = "$shots\$name.cast"; New-Cast $d
    $made = "$shots\$name 1080p.mp4"
    $steps = switch ($name) {
      "hevc" { "click 1015 341; wait 5; shot $at/render-hevc.png" }
      "quit" { "click 1105 303; wait 0.3; click 1015 341; wait 0.5" }
      default { "click 1105 303; wait 0.3; click 1015 341; wait 40; shot $at/render-$name.png" }
    }
    $hold = $null
    if ($name -eq "held") { [IO.File]::WriteAllText($made, "an earlier render"); $hold = Hold $made "Read" }
    try { $r = Wait-Tool (Start-Tool "tour", "$render$steps", $d) 120 } finally { if ($hold) { $hold.Dispose() } }
    Expect "tour render $name" $r | Out-Null
    Note "tour render $name`: $($r.code) $(Cut-Text $r.err 200); left: $((Get-ChildItem $shots -File -Filter "$name *" | ForEach-Object { "[$($_.Name) $($_.Length)]" }) -join ' ')"
    $parts = @(Get-ChildItem $shots -Filter "$name *.part")
    if ($parts -and $name -ne "held") { Fail "tour render $name`: left behind: $(($parts | ForEach-Object Name) -join ', ')" }
    if ($name -eq "done" -and -not (Test-Path -LiteralPath $made)) { Fail "tour render done: the app made no video" }
  }
  Get-ChildItem $shots -Filter *.png | Copy-Item -Destination $out
}

Phase "antivirus" {
  try {
    Set-MpPreference -DisableRealtimeMonitoring $false
    Start-Sleep 3
    $on = (Get-MpComputerStatus).RealTimeProtectionEnabled
  } catch { Note "antivirus: Defender cannot be turned on: $_"; return }
  Note "antivirus: real time protection is $on"
  if (-not $on) { return }
  $d = "$Lab\work\av\av.cast"; New-Cast $d
  foreach ($i in 1..6) { Expect "render with Defender on, $i" (Invoke-Cli "render_video", $d, "--size", "720", "--fps", "30", "--codec", "H264") ok | Out-Null }
  foreach ($i in 1..15) { if (-not (Expect "edit with Defender on, $i" (Edit-Cast $d @{ op = "trim"; from = 0.01 * $i }) ok)) { break } }
  Expect-NoParts "with Defender on" "$Lab\work\av"
}

Phase "record" {
  $dir = "$Lab\work\record\CON.cast"
  $r = Invoke-Cli "sources"
  Expect "sources" $r | Out-Null
  Note "sources: $(Cut-Text "$($r.out) $($r.err)" 300)"
  if ($r.code -ne 0) { return }
  foreach ($name in "plain `u{F1} `u{1F389}.cast", "CON.cast") {
    $dir = "$Lab\work\record\$name"
    $r = Invoke-Cli "record", "3", $dir, "sound" -Seconds 60
    Expect "record into $name" $r | Out-Null
    Note "record into $name`: $($r.code) $(Cut-Text "$($r.out) $($r.err)" 250)"
    if ($r.code -eq 0) { Expect "export of what was recorded into $name" (Export $dir "$dir.mp4") ok | Out-Null }
  }
}

$summary = @("$($script:failures.Count) failures") + ($script:failures | ForEach-Object { "FAIL $_" }) + ($script:notes | ForEach-Object { "note $_" })
$summary | Set-Content "$out\summary.txt" -Encoding utf8
Write-Host "=== done in $([int]$script:clock.Elapsed.TotalSeconds) s: $($script:failures.Count) failures"
$script:failures | ForEach-Object { Write-Host "FAIL $_" }
exit [int]($script:failures.Count -gt 0)

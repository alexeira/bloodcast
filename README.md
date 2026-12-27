![Bloodcast, a screen recorder that moves the camera for you](assets/banner.png)

# Bloodcast

A native screen recorder for macOS and Windows that moves the camera for you, written in [Blood](https://blood-lang.org).
Point at a window, press the drop, and every burst of clicks becomes a zoom that follows your pointer.

> [!WARNING]
> **Early alpha.** Blood itself is pre-alpha and changes without notice, and so will this. It has only been
> tried on a couple of Macs and one Windows PC, with one display each. Keep the original of anything you cannot
> record twice.

![Pointing at a window, following a click, aiming a zoom by hand and rendering](assets/demo.webp)

## What it does

- **Records** a screen, a window or part of the screen at up to 60 frames a second. The controls never show in the video.
- **Follows you.** Clicks become zooms, and the camera moves in straight, eased lines. Any zoom can be aimed by hand
  instead, and one amount sets every zoom or just the selected one.
- **Records you too.** Your camera, a microphone and the sound of the computer, each in a file of its own, so all of it can
  still be changed afterwards. The camera steps aside before your pointer reaches it.
- **Cuts and writes.** Take out any part with two clicks and bring it back with one, put titles over the video, and undo
  anything. The recording itself is never touched.
- **Captions from your voice**, with the word being said in red. You choose the speech model, and it runs on your
  computer.
- **Speeds up the slow parts.** Any piece from 0.25× to 16×, and a voice keeps its pitch.
- **Redraws the pointer**, smoothed and sharp at any zoom, with motion blur and a splash on each click: a ring with beads,
  a ripple, a soft pulse, streaks or a splatter, or none.
- **Backdrops of your own.** Choose a pattern, a plain solid, ground and ink colours for any pattern, or an image that
  fills the canvas without stretching. An image is copied into the recording's folder and stays with it.
- **Crops the picture.** Trim the recording to the part you want: drag the frame on the picture or type its numbers,
  lock width and height together, and reset whenever. The pointer and its click splashes outside hide; zooms stay and
  aim at the nearest visible edge; and the recording's own shape follows the crop while the other shapes stay put.
- **Renders fast.** 1080p at 4.7 times real time on an M3.
- **Settings in one sheet.** The gear opens General, Recording, Updates and About. Automatic updates install when you
  quit, and What's new opens once after an update when there are new cards to see, with a look at the new bits and the changelog.
- **Stays on your computer.** No account and no telemetry, and recordings never leave it. The app you download asks
  GitHub once a day whether there is a newer version, and you can [turn that off](#updates). A speech model is downloaded
  from Hugging Face only when you ask for it.

## Try it

### On a Mac

It needs Apple Silicon and macOS 15 or later. In a terminal:

```sh
curl -fsSL https://raw.githubusercontent.com/alexeira/bloodcast/main/install.sh | sh
```

![A drop falls in the terminal and spells the name](assets/install.webp)

It checks the signature of the release and moves the app to Applications. [Read it first](install.sh) if you like.

Or download [Bloodcast.dmg](https://github.com/alexeira/bloodcast/releases/latest/download/Bloodcast.dmg) and drag the app to
Applications. The alpha is not notarized by Apple, so macOS blocks it the first time you open it this way: allow it in
System Settings → Privacy & Security → Open Anyway.

macOS asks for the screen recording permission the first time. Allow it, then open the app again. It asks for the
camera and the microphone only when you turn them on.

### On Windows

The first version for Windows, and the least tried: so far on one PC with Windows 11 and an NVIDIA card. It is meant for
64-bit Windows 11.

Download [Bloodcast-windows.zip](https://github.com/alexeira/bloodcast/releases/latest/download/Bloodcast-windows.zip),
extract all of it and open `Bloodcast.exe`. It is not signed, so Windows may warn about an unknown publisher: More info →
Run anyway. Keep the folder somewhere of yours, as Documents: the app writes there when it updates.

If it does not work on yours, [tell me](https://github.com/alexeira/bloodcast/issues) which graphics card it has.

### Updates

When there is a newer version, the bar shows UPDATE; one click downloads it, and RESTART or quitting installs it. The
settings sheet (gear, or Version) shows the update's state, checks again, and can install updates automatically when
you quit. After an update, What's new opens once when there are new cards to see, with every unseen version's cards and changelog notes; a fix-only update does not interrupt, and About opens the changelog again. Every update is checked
against a key inside the app before anything is replaced. To stop looking for them on the Mac:

```sh
defaults write dev.bloodcast.app SkipUpdateCheck -bool true
```

And on Windows, in PowerShell:

```powershell
New-Item -Force "$env:APPDATA\Bloodcast\skip-update-check"
```

### Build it yourself

With [Blood](https://github.com/anomalyco/blood) installed, on a Mac:

```sh
git clone https://github.com/alexeira/bloodcast && cd bloodcast
scripts/bundle.sh && open Bloodcast.app
```

Without a signing certificate macOS ties the screen permission to one exact build. After building again, clear it and
allow it once more:

```sh
tccutil reset ScreenCapture dev.bloodcast.app
```

On Windows it also takes LLVM, PowerShell 7 and Visual Studio's C++ build tools. Then `scripts\windows-app.ps1` leaves the
app in `dist\windows`.

## Use it

On Windows, Ctrl takes the place of Cmd.

| Do | How |
|---|---|
| Change settings | the gear on the bar or in the editor: General, Recording, Updates, About and the licences |
| Choose what to record | SCREEN, WINDOW or AREA on the bar, then point at it. A click keeps a window; an area is drawn, moved and stretched |
| Record | press the drop, or Return |
| Stop | Shift Cmd 2 anywhere, or STOP |
| Record your camera, a microphone, the computer's sound | their switches on the bar. The settings beside them choose which, the countdown and the save folder |
| Pause, start again, throw away | beside the timer. The last two ask first |
| Move the bar | drag its six dots. A double click on them sends it back |
| Open an earlier recording | RECORDINGS on the bar |
| Play, step a frame, step a second | Space, arrows, Shift arrows |
| Add a zoom | click the empty lane under the artery, or Z at the playhead |
| Move, stretch or remove a zoom | drag it, drag its ends, Backspace |
| Aim a zoom by hand | select it, MANUAL, then drag the frame on the picture |
| Set the zoom amount | select a zoom for its own amount, or turn "amount (all zooms)" to set every zoom and new ones |
| Change the backdrop | Backdrop on the rail: choose a pattern, a solid, or an image; ground and ink colour the patterns, and original colours brings them back |
| Crop the recording | Backdrop on the rail: crop, drag the frame on the picture or type left, top, width and height; LOCK keeps the ratio, reset clears it, DONE keeps it |
| Choose the click splash | Pointer on the rail: OFF, RING, RIPPLE, PULSE, STREAKS or SPLATTER |
| Open what a selection belongs to | click a zoom, a text, a caption, the camera picture or the recorded pointer on the picture; the matching section opens on the rail |
| Change the pointer | Pointer on the rail: cursor size, smoothing, motion blur and the click splash |
| Trim | drag either end of the artery |
| Cut a stretch out | the scissors, then click where it starts and where it ends, and Backspace. C, S or Cmd or Ctrl+B cut at the playhead |
| Bring back what was cut | click the pin on the join, drag an edge beside it, or show cuts |
| Write on the video | T, then drag the text on the picture |
| Change the speed | click a piece of the artery, or all of it when nothing is cut, and choose |
| Write captions | Text on the rail, then CAPTIONS: get a model, then WRITE CAPTIONS. Click one to correct its words |
| Undo, redo | Cmd or Ctrl+Z, with Shift to redo |
| Render | Cmd E, or RENDER at the top right. The button shows the progress, and opens the render settings and their result |

Recordings live in `~/Movies/Bloodcast`, one folder each, with the finished videos beside them.

![The editor, with a text over the video and a part cut out](assets/editor.png)

## How fast

Measured on an M3 with 16 GB: a 16 s window recording at 60 fps.

| Output | Time | Speed |
|---|---|---|
| 1080p H.265 | 3.4 s | 4.7× real time |
| 1080p H.264 | 4.7 s | 3.4× |
| 4K H.265 | 11.4 s | 1.4× |

The Mac's video encoder is the limit. `ffmpeg` with VideoToolbox takes 3.3 s and 11.3 s just to transcode the same
frames, and more encoders at once are no faster on this chip. Composing costs the GPU 0.8 ms a frame at 1080p.

It limits recording too. An M3 keeps up with a 4K screen at 60 fps, but loses about one frame in ten of a 5K one in
constant motion. A window or an area is lighter than the whole screen. When a screen or an area stops for a tenth of a
second or more while it moves, the editor says when. macOS does not tell enough to know it of a window.

## How it is built

Everything in this repository is Blood, with shaders in Metal's own language: it calls ScreenCaptureKit, AVFoundation
and Metal directly, and their counterparts on Windows. Windows and text come from Blood's `ui` package, which has Objective-C underneath.

| Where | What |
|---|---|
| `src/motion.blood` | zooms, camera and pointer springs; pure and property tested |
| `src/project.blood` | a recording and its edits, on disk |
| `src/recording.blood`, `src/stage.blood` | what a recording holds, and where it lands on the canvas |
| `src/platform.blood` | everything the app asks of the system, and the entry point |
| `src/mac/` | the macOS side of it: capture, compositor, export, playback, updates |
| `src/win/` | the same for Windows, with Direct3D and Media Foundation |
| `src/camera.blood` | where the picture of the camera goes, and when it moves aside |
| `src/mac/living.blood` | the artery and the drop |
| `src/ui/` | the state, with a file for each thing the app does; then views, painting and loop |
| `src/ui/tour.blood` | drives the real interface from a script, without showing a window |
| `src/update.blood`, `scripts/release.sh` | signed updates, and how they are made |
| `install.sh`, `scripts/disk-image.sh` | the two ways to install it on a Mac |
| `scripts/windows-app.ps1` | the app for Windows, in a zip |

Every file shares the namespace `bloodcast`: folders sort the code and mean nothing to the compiler. Tests sit beside
what they test.

```sh
scripts/check.sh    # what CI runs
blood build -o bloodcast
./bloodcast tour "wait 1; click 246 749; wait 1; say; shot zoom.png" some.cast
```

## Not there yet

Subtitles from your voice, an app notarized by Apple, a signed one for Windows, Linux.

## Contributing

Bugs, ideas and pull requests are welcome: start with [CONTRIBUTING.md](CONTRIBUTING.md). Report anything that touches
security or privacy [in private](SECURITY.md).

## Licence

[MIT](LICENSE). The fonts are Open Mono and Anton, both under the SIL Open Font License (`assets/fonts`).

The look is a tribute to [blood-lang.org](https://blood-lang.org), whose site appears in the pictures. This project is not part of Blood.

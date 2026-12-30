![Bloodcast, a screen recorder that moves the camera for you](assets/banner.png)

# Bloodcast

A native screen recorder for macOS, Windows and Linux that moves the camera for you, written in [Blood](https://blood-lang.org).
Point at a window, press the drop, and every burst of clicks becomes a zoom that follows your pointer (on Linux, once [a rule](#linux) lets it see your clicks). Then edit it
yourself, or [ask your agent](#let-your-agent-edit).

**[bloodcast.alexeira.com](https://bloodcast.alexeira.com)**: see it, and record a take right on the page. [En español](https://bloodcast.alexeira.com/es/).

![Pointing at a window, following a click, aiming a zoom by hand and rendering](assets/demo.webp)

> [!WARNING]
> **Early alpha.** Blood itself is pre-alpha and changes without notice, and so will this. It has only been
> tried on a couple of Macs, one Windows PC and one Linux laptop. Keep the original of anything you cannot record twice.

## Get it

On a Mac with Apple Silicon and macOS 15 or later:

```sh
curl -fsSL https://raw.githubusercontent.com/alexeira/bloodcast/main/install.sh | sh
```

[Read it first](install.sh) if you like: it checks the signature of the release and moves the app to Applications. macOS
asks for the screen recording permission the first time. Allow it, then open the app again.

On 64-bit Windows 11, paste this in PowerShell:

```powershell
irm https://raw.githubusercontent.com/alexeira/bloodcast/main/install.ps1 | iex
```

[Read it first](install.ps1) if you like: it checks the signature of the release, puts the app in `%LOCALAPPDATA%\Programs\Bloodcast`
for you alone and adds it to the start menu.

### Linux

On a 64-bit PC with Wayland, the same line as on a Mac installs it for you alone, under `~/.local`, and checks its signature:

```sh
curl -fsSL https://raw.githubusercontent.com/alexeira/bloodcast/main/install.sh | sh
```

On Debian 12, Ubuntu 24.04 and later there is a package too, [bloodcast_amd64.deb](https://github.com/alexeira/bloodcast/releases/latest/download/bloodcast_amd64.deb),
which brings what it needs: `sudo apt install ./bloodcast_amd64.deb`. It does not look for updates by itself.

It has been tried on GNOME, KDE Plasma, niri, sway and Hyprland, on a laptop with Intel graphics. X11 is not supported.

<details>
<summary>What it needs, your clicks, and keys from any app</summary>

It takes PipeWire, GStreamer with its plugins, and the desktop portal of your desktop. Most desktops have nearly all of it:

```sh
# Arch
sudo pacman -S --needed gst-plugins-{base,good,bad,ugly} gst-libav gst-plugin-{pipewire,va} libsoup3 libglvnd wl-clipboard
# Fedora
sudo dnf install gstreamer1-plugins-{good,bad-free} gstreamer1-plugin-{libav,openh264} pipewire-gstreamer libsoup3 libglvnd-opengl wl-clipboard
```

Fedora leaves H.265 out: render in H.264 there, or add the codecs of RPM Fusion.

**Clicks.** Wayland tells no app of a click outside its own windows, so the zooms that follow yours take a rule for the mouse and
the touchpad. The `.deb` brings it. Otherwise:

```sh
sudo cp ~/.local/share/bloodcast/app/linux/70-bloodcast.rules /etc/udev/rules.d/
sudo udevadm control --reload && sudo udevadm trigger -s input
```

**Keys from any app.** On GNOME and KDE turn on Keys from any app in the settings, under Recording, and your desktop asks
whether to give keys to stop a recording and to take a screenshot, Ctrl+Shift+2 and Ctrl+Shift+1 if they are free. Anywhere
else, or if you refuse, bind keys of your desktop to `bloodcast stop` and `bloodcast shot`.

**Shortcuts on screen** take one more rule, `71-bloodcast-shortcuts.rules`, installed the same way. Think before you do: with it
**any program you run can read everything you type**, passwords too. Bloodcast keeps only the shortcuts, but it cannot answer for the
rest. Delete the file from `/etc/udev/rules.d` and restart to close the keyboard again.

What Wayland does not let an app do: the bar is in a recording of the whole screen, as nothing can leave it out, and
the system asks what to record or to take every time. A screenshot hides Bloodcast's windows first, and its key remembers the
screen you gave it where the desktop allows. Copying a picture takes `wl-clipboard`. On GNOME the bar opens in the middle and is moved as any window. sway does not say where the
pointer is: it comes inside the picture as it is, and zooms there are aimed by hand.

To take it away: `~/.local/share/bloodcast/app/install.sh --remove`.

</details>

<details>
<summary>A disk image for the Mac, a zip for Windows, and updates</summary>

[Bloodcast.dmg](https://github.com/alexeira/bloodcast/releases/latest/download/Bloodcast.dmg) works too. The alpha is not
notarized by Apple, so macOS blocks it the first time you open it this way: allow it in System Settings → Privacy &
Security → Open Anyway.

On Windows, [Bloodcast-windows.zip](https://github.com/alexeira/bloodcast/releases/latest/download/Bloodcast-windows.zip) works too: extract all
of it to a folder of yours, as Documents, and open `Bloodcast.exe`. It is not signed: More info → Run anyway. To take away the one that
the line installs, run `$env:BLOODCAST_REMOVE = 1` and then the same line.

When there is a newer version the bar shows UPDATE. One click downloads it, and RESTART or quitting installs it. Every
update is checked against a key inside the app before anything is replaced. The settings can install them on their own,
and this stops looking for them, on a Mac, on Windows and on Linux:

```sh
defaults write dev.bloodcast.app SkipUpdateCheck -bool true
```

```powershell
New-Item -Force "$env:APPDATA\Bloodcast\skip-update-check"
```

```sh
touch ~/.config/bloodcast/skip-update-check
```

</details>

## What it does

- **Records** a screen, a window or an area at up to 60 frames a second, with your camera, a microphone and the sound of the
  computer. Each goes to a file of its own, so all of it can still be changed afterwards. Every recording waits in the tray,
  where you can scroll through them, find one by its name or date, rename it in place, or send it to the Trash. If the app
  closes in the middle of a recording, it offers to recover it, on a Mac, on Windows and on Linux.
- **Takes screenshots** of a screen, a window or an area, with a backdrop, margin, corners and shadow
  of your choice, copied at once and saved when you want.
- **Follows you.** Clicks become zooms (on Linux with [a rule](#linux) for the mouse), and any zoom can be aimed by hand. The pointer is drawn again, smooth and sharp, and
  each click splashes. Arrows, boxes and spotlights point at what matters, for a moment or for the whole recording.
- **Cuts, speeds and titles.** Take out any part and bring it back with a click, play the slow parts at up to 16×, or select
  words in the transcript and cut there; filler words are found for you, and nothing goes until you choose it. Write over
  the video, and turn on shortcuts on screen in the settings when you want them; only shortcuts are kept, never what you
  type. The recording itself is never touched.
- **Captions from your voice**, with the word being said in colour, and saved as `.srt` too. The speech model runs on your
  computer. Set the volume of the computer and of the microphone, see their waves on the timeline, and take out the silences
  with one button; when it is not sure, it cuts nothing.
- **Dresses it.** Patterns, colours or an image of yours behind it, cropped as you like, wide, square or vertical. Cover a
  part of the picture with a blur, pixels or a solid colour: it stays on what it hides through zoom and cuts, and the
  original recording still has it. Save how a recording looks as a style, use it on another, or have every new recording
  start with it.
- **Renders fast, and shares.** 1080p at 4.7 times real time on an M3. Render a GIF, and copy any finished file to paste it
  in a chat.
- **Stays on your computer.** No account and no telemetry. It connects to look for a newer version once a day, and to
  download a speech model when you ask for one.

## Let your agent edit

Install Bloodcast, and paste this in Claude Code, Codex, Cursor or any agent that speaks MCP:

```text
Connect yourself to Bloodcast, the screen recorder on this computer: https://github.com/alexeira/bloodcast/blob/main/docs/agents.md
```

<details>
<summary>Or connect it yourself</summary>

```sh
claude mcp add --scope user bloodcast -- /Applications/Bloodcast.app/Contents/MacOS/Bloodcast mcp
```

```sh
codex mcp add bloodcast -- /Applications/Bloodcast.app/Contents/MacOS/Bloodcast mcp
```

```sh
gemini mcp add --scope user bloodcast /Applications/Bloodcast.app/Contents/MacOS/Bloodcast mcp
```

```sh
opencode mcp add --global bloodcast -- /Applications/Bloodcast.app/Contents/MacOS/Bloodcast mcp
```

Cursor, Claude Desktop and most others take it in their settings:

```json
{ "mcpServers": { "bloodcast": { "command": "/Applications/Bloodcast.app/Contents/MacOS/Bloodcast", "args": ["mcp"] } } }
```

On Windows the command is the `Bloodcast.exe` of its folder, and on Linux it is `bloodcast`. The app has all of these ready to copy, with its own path, in the
settings, under Agents.

</details>

Then ask for the video you want:

```text
Clean up my last Bloodcast recording: cut the silences, add captions and a short title,
put sunset.png behind it and give the clicks a yellow splatter.
```

It looks at frames of its own work and corrects them. With the recording open in the editor you watch it happen, and undo what you do not like.

The same tools are commands, for you or a script. On a Mac this gives them their name; on Windows they are those of
`bloodcast-cli.exe`, and on Linux `bloodcast` is already there:

```sh
printf '#!/bin/sh\nexec /Applications/Bloodcast.app/Contents/MacOS/Bloodcast "$@"\n' | sudo tee /usr/local/bin/bloodcast >/dev/null
sudo chmod +x /usr/local/bin/bloodcast
```

```sh
bloodcast list-recordings --limit 5
bloodcast write-captions "My recording"
bloodcast render-video "My recording" --size 1080
```

And a local HTTP API, for programs of this computer that have its token:

```sh
bloodcast serve
```

An agent cannot record your screen unless you add `--allow-recording`. What it reads or sees of a recording goes to
whoever runs its model. [docs/agents.md](docs/agents.md) is written for agents: how to
connect, recipes, and every tool.

## Use it

On Windows and Linux, Ctrl takes the place of Cmd.

| Do | How |
|---|---|
| Record | choose SCREEN, WINDOW or AREA on the bar, point at it, and press the drop or Return. On Linux the system asks which screen or window, and an area is dragged on a picture of the screen |
| Take a screenshot | SHOT on the bar, then SCREEN, WINDOW or AREA. Shift Cmd 1, Ctrl Shift 1 on Windows, or the key you [gave it](#linux) on Linux |
| Stop | Shift Cmd 2 anywhere, or STOP. On Linux, the key you [gave it](#linux) |
| Play, step a frame, step a second | Space, arrows, Shift arrows |
| Add a zoom, and aim it | Z at the playhead, or click the empty lane under the artery. Select it, MANUAL, and drag the frame |
| Cut a stretch out | the scissors, click where it starts and where it ends, and Backspace. Click the pin on the join to bring it back |
| Change the speed | click a piece of the artery and choose |
| Write on the video | T, then drag the text on the picture |
| Write captions | Text on the rail, CAPTIONS, download the model, WRITE CAPTIONS |
| Undo, redo | Cmd Z, Shift Cmd Z |
| Render | Cmd E, or RENDER |

![The editor, with a text over the video and a part cut out](assets/editor.png)

<details>
<summary>Everything else</summary>

| Do | How |
|---|---|
| Record your camera, a microphone, the computer's sound | their switches on the bar. The settings beside them choose which, the countdown and the save folder |
| Pause, start again, throw away | beside the timer. The last two ask first |
| Move the bar | drag its six dots. A double click on them sends it back |
| Open an earlier recording | RECORDINGS on the bar |
| Trim | drag either end of the artery |
| Cut at the playhead | C, S or Cmd B |
| Move, stretch or remove a zoom | drag it, drag its ends, Backspace |
| Set the zoom amount | select a zoom for its own amount, or turn "amount (all zooms)" to set every zoom and new ones |
| Change the backdrop | Backdrop on the rail: a pattern, a solid or an image. Ground and ink colour the patterns |
| Crop the recording | Backdrop on the rail, crop, and drag the frame or type its numbers. LOCK keeps the ratio, reset clears it |
| Change the pointer and the click splash | Pointer on the rail |
| Open what a selection belongs to | click a zoom, a text, a caption, the camera or the pointer, and its section opens |
| Change settings | the gear: General, Recording, Models, Agents, Updates and About |
| Change the speech model or its language | the gear, Models, or Change beside the model in CAPTIONS |
| Hide part of the picture | Cover on the rail: ADD COVER, drag its frame, then BLUR, PIXELS or SOLID |
| Point at something | Cover on the rail, MARK, then add an arrow, a box or a spotlight |
| Set volume, or take out silences | Audio on the rail: the volume of each track, and REMOVE PAUSES |
| Save how a recording looks | Backdrop on the rail: styles, save this look; use one for new recordings |
| Render a GIF, or copy a result | RENDER, choose GIF; copy the finished file beside it |
| Find an earlier recording | RECORDINGS on the bar: search, scroll, rename or send it to the Trash |
| Show shortcuts on screen | the gear, Recording, Show shortcuts; off by default, and only shortcuts are kept |

</details>

Recordings live in `~/Movies/Bloodcast`, or `Videos/Bloodcast` on Windows and Linux, one folder each, with the finished videos beside them.

## How fast

A 16 s window recording at 60 fps, on an M3 with 16 GB. The Mac's video encoder is the limit: composing costs the GPU
0.8 ms a frame at 1080p.

| Output | Time | Speed |
|---|---|---|
| 1080p H.265 | 3.4 s | 4.7× real time |
| 1080p H.264 | 4.7 s | 3.4× |
| 4K H.265 | 11.4 s | 1.4× |

On Linux, a laptop with Iris Xe graphics renders 1080p H.265 at 1.3 to 2.3 times real time, the more there is moving the slower. It
records a 1080p screen at 60 fps without losing a frame, and loses about one in five of a 4K one in constant motion.

It limits recording too: an M3 keeps up with a 4K screen at 60 fps, but loses about one frame in ten of a 5K one in constant
motion. When a screen or an area stops for a tenth of a second or more while it moves, the editor says when.

## Not there yet

An app notarized by Apple, a signed one for Windows, and Linux on ARM.

## Contributing

With [Blood](https://github.com/anomalyco/blood) installed, on a Mac:

```sh
git clone https://github.com/alexeira/bloodcast && cd bloodcast
scripts/bundle.sh && open Bloodcast.app
```

Everything in this repository is Blood, with shaders in the system's own language, and no web view.
[CONTRIBUTING.md](CONTRIBUTING.md) says where everything is and how to try a change. Bugs, ideas and pull requests are
welcome, and anything that touches security or privacy goes [in private](SECURITY.md).

## Sponsor

Bloodcast is free and MIT. If it saves you time, you can help pay for the tokens.

[![Sponsor on GitHub](assets/sponsor-github.svg)](https://github.com/sponsors/alexeira)
![Wallbit: $alexander-pincheira](assets/sponsor-wallbit.svg)

With Wallbit, send it to the tag `$alexander-pincheira`. There is no fee between accounts.

## Licence

[MIT](LICENSE). The fonts are Open Mono and Anton, both under the SIL Open Font License (`assets/fonts`).

The look is a tribute to [blood-lang.org](https://blood-lang.org). This project is not part of Blood.

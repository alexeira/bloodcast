# Changelog

## 0.9.2-alpha

- **Speech models have their place.** Models, in the settings, is where you download, change and remove them, and choose the language, without a recording open.
- **Change the model whenever you want.** The captions say which one writes them, with Change beside it. What is already written stays until you write it again.
- **Removing the one in use is safe.** Another on your computer takes its place, if there is one.
- **Your agent uses your model.** Unless told otherwise, it writes captions with the one you chose.

## 0.9.1-alpha

- **Bloodcast speaks Spanish.** It follows your system's language, or choose English or Español in the settings, under General.
- **Volume for one piece.** Split the video, click a track's waves, and set the volume of that piece or mute it, without touching the rest.
- **Settings that are not lost.** If their file is damaged, Bloodcast says so and keeps it aside, instead of starting over in silence.
- **Exports whole or not at all.** A video that is stopped halfway no longer leaves half a file, nor replaces the one you had.
- **Recordings that survive a logout on Linux.** Closing the session ends a recording well and keeps it.
- **Clearer about windows on Linux.** When your desktop lists none to record, Bloodcast says why instead of showing an empty list.

## 0.9.0-alpha

- **Bloodcast on Linux.** Record, edit and render on a 64-bit PC with Wayland, with zooms, covers, marks, captions from your voice, GIF and your agent. Tried on GNOME, KDE Plasma, niri, sway and Hyprland.
- **One line to install it, or a package.** The same line as on a Mac installs it for you alone and checks its signature, and it updates itself. There is a `.deb` for Debian and Ubuntu.
- **Screenshots on Linux too.** Of a screen, a window or an area, with your backdrop, copied at once. Copying takes `wl-clipboard`.
- **Your system picks what is recorded.** On Linux its own dialog asks for the screen or the window, every time, and an area is dragged on a picture of the screen. The bar is in a recording of the whole screen.
- **Clicks and shortcuts with your permission.** Linux keeps the mouse and the keyboard from apps. A rule that you install opens the clicks, and another, off unless you want it, the shortcuts.
- **Keys from any app on Linux.** GNOME and KDE can give you keys to stop a recording and to take a screenshot, if you allow it. Anywhere else, or if you do not, bind them to `bloodcast stop` and `bloodcast shot`.
- **A recording cut short can be saved on Linux too.** If the app or the computer goes down in the middle of one, the bar offers to recover it.
- **Warnings while you record.** On Mac, Windows and Linux, Bloodcast says when your microphone is muted in the system (on Linux, when nothing comes from it), and ends a recording well, and keeps it, when the disk is almost full.
- **White covers are white.** A white solid cover came out black since 0.8.1.
- **Screenshots look as they are saved.** The card and the editor show them sharp, a small one at its own size, and the corners of an area are easier to take.

## 0.8.2-alpha

- **Screenshots.** Choose `SHOT` in the bar, then a screen, a window or an area. The picture gets your backdrop and is copied at once, ready to paste.
- **Dress it your way.** Put a pattern, a colour or an image of yours behind it, and set the margin, the corners and the shadow. The next one starts with the same look.
- **A shortcut for it.** Shift+Cmd+1 on a Mac and Ctrl+Shift+1 on Windows open the choice of an area over whatever you are doing, and leave you there after the picture. Space changes to a window and back. Change the keys in the settings, under General.
- **Save when you want.** Saved screenshots go to a `Screenshots` folder beside your recordings. Those you do not save are removed.
- **Cleaner captures of Bloodcast.** With "Show Bloodcast in captures" on, the veil and the frame that choose an area no longer appear in them.
- **Sound you can see and pick.** Each track on the timeline has its name, and its waves grow and shrink with its volume. Click one to open its controls.
- **Find a recording faster.** The tray shows eight at once, with a search by name or date.

## 0.8.1-alpha

- **A recording cut short can be saved on Windows too.** If the app closes in the middle of one, the bar offers to recover it the next time you open it.
- **Covers can be resized again.** Drag any corner or side on the picture, or the ends of its bar on the timeline.
- **Finer pixels.** The squares are small now, and what is under them is as hidden as before.
- **Solid covers in your colour.** They start in red. Those you already had were almost black and turn red too, until you choose another colour.
- **Covers come and go softly.** They fade in just before their time and out just after it, and hide everything in between.

## 0.8.0-alpha

- **A recording cut short can be saved.** If the app closes in the middle of one, the bar offers to recover it, with its picture, sound, pointer and clicks. On a Mac for now.
- **Every recording in the tray.** Scroll through all of them, find one by its name or date, rename it in place, or send it to the Trash.
- **Hide what others should not see.** Cover a part of the picture with a blur, pixels or a solid colour. It stays on what it hides through zoom and cuts, and no text can be read through it. The original recording still has it.
- **Point at it.** Arrows, boxes and spotlights, for a moment or for the whole recording.
- **Cut the video by its words.** Select words in the transcript and the video is cut there. Filler words are found for you, and nothing goes until you choose it.
- **Sound at hand.** Set the volume of the computer and of the microphone, see their waves on the timeline, and take out the silences with one button. When it is not sure, it cuts nothing.
- **Shortcuts on screen.** Off until you turn it on in the settings. Only shortcuts are kept, never what you type.
- **Styles.** Save how a recording looks, use it on another, or have every new recording start with it.
- **GIF, and copy.** Render a GIF, and copy any finished file to paste it in a chat.
- **One look for every control.** What is on turns red, and the settings open in a window that fits them.
- **More for your agent.** Covers, marks, words, silences, shortcuts, styles and GIF, with the same limits you have. It cannot delete recordings or styles.
- **Bloodcast in captures.** Its bar and menus stay out of your recordings. Turn on "Show Bloodcast in captures" in the settings when you want them in, or need a screenshot of its menu.
- A recording with covers that is opened in an earlier version shows what they hid, and loses them if it is changed there.

## 0.7.0-alpha

- **Your agent can edit for you.** Connect Claude, Codex or anything that speaks MCP from the settings, under Agents, and ask: take the silences out, zoom in here, write captions, make it vertical, render. It sees frames of what it makes.
- **You watch it work.** With the recording open in the editor, what the agent changes shows within a second, and undo takes it back.
- **The same from the terminal and over HTTP.** Every tool is a command, such as `bloodcast render-video` (`bloodcast-cli.exe` on Windows), and `bloodcast serve` gives a local API to programs of this computer that have its token.
- **It films only if you say so.** An agent cannot record your screen unless you start the server with `--allow-recording`.
- **A guide for agents.** `docs/agents.md`, or `bloodcast guide`, says how to connect, with recipes and every tool.
- **The countdown can be chosen again.** OFF, 3 S, 5 S and 10 S in the settings each select their own, and only the one under the pointer lights up.
- **News that waits for you.** What's new shows the cards of every version you skipped, and stays quiet when a version has none.

## 0.6.0-alpha

- **Backdrops of your own.** Pick an image for the backdrop, or choose ground and ink colours for a pattern or a plain solid. Images are copied into the recording and fit every shape without stretching.
- **Five click splashes.** Ring, Ripple, Pulse, Streaks and Splatter, each with its own colour. They sit as live tiles in the Pointer panel, with up to four clicks at once.
- **One zoom amount for all zooms.** New zooms take the amount you set, turning it updates every zoom, and a selected zoom can still have its own amount.
- **A rail for the editor.** Backdrop, Zoom, Pointer, Camera and Text live on a rail that opens the right panel as you pick. Render settings are one button away and show how the render is going.
- **A colour picker everywhere.** Click any colour swatch to pick a colour with a square and a hue bar, or type the hex. Escape or a click outside closes it.
- **Crop the picture.** Drag the crop frame on the picture or type its edges. The pointer and splashes outside it hide, and zooms stay aimed at what is visible.
- **Old recordings keep their edits.** Zooms, backdrops, pointer settings and splash choice stay as they were; their clicks draw the new splashes.
- A recording with a backdrop image or colours, a crop, a splash choice or an amount for all zooms that is opened and changed in an earlier version loses them.
- **Settings and updates in one place.** The gear opens a sheet for General, Recording, Updates and About, with licences. Updates checks for a new version, downloads it with progress you can cancel, and installs it only when you quit or restart. It never restarts on its own.
- **What's new after an update.** Five small things to try and the full changelog, shown once at a quiet moment on Home and again from About.

## 0.5.1-alpha

- The editor no longer jumps as the captions arrive: a recording with sound keeps their place in
  the timeline from the start.
- With the first text the timeline makes room for it smoothly, instead of in one jump.

## 0.5.0-alpha

- Captions from your voice, with the word being said in blood red. You choose the speech model from three, it is
  downloaded once, and it listens on your own computer: the voice never leaves it. Correct the words, choose how they
  look, drag them where you want, and save them as `.srt` too.
- Speed: click a piece of the video and choose from 0.25× to 16×. A voice keeps its pitch, and the sound of a piece is
  on until you turn it off.
- Drag the mark of a cut to move it. What was removed there moves with it, as long as it was.
- The controls over the timeline are icons with more room, with play in the middle, and none of them moves as you select
  something. Each says what it does and its key under the pointer.
- The camera moves as you like: calm, smooth, quick or eased, with its speed and the smoothing of the pointer.
- Renders at 30, 60 or 120 frames a second. At 120 the video says that it is not slow motion, which QuickTime Player and
  Photos would take it for.
- The preview moves more evenly while it plays.
- A recording with captions or speeds that is opened and changed in an earlier version loses them.

## 0.4.1-alpha

- Rendering on a Mac no longer stops half way, sometimes, when the recording has sound.
- Only the Mac changes: the app for Windows is still 0.4.0.

## 0.4.0-alpha

- Cuts: take the scissors, click where the part you do not want begins and where it ends, and Backspace removes it. The
  timeline closes over it, and a click on the scissors that stay there brings it back. The recording is never touched.
- Texts: T writes words over the video. Drag them where you want, choose how they look, and say when they come and go.
  They stay put while the camera moves in, or follow the zoom.
- Undo and redo for everything the editor changes, with their own buttons and Cmd or Ctrl+Z.
- A recording with cuts or texts that is opened and changed in an earlier version loses them.

## 0.3.1-alpha

- Bloodcast for Windows updates itself: the bar says when a version is out, and one click installs it. The version for
  Windows of 0.3.0 cannot do it yet, so this one is downloaded by hand once.

## 0.3.0-alpha

- The first version for Windows, in `Bloodcast-windows.zip`: records a screen, a window or an area with sound, a
  microphone and a camera, and has the same editor and render. Experimental: it has only been tried on one PC with an
  NVIDIA card, it is not signed and it does not update itself.
- Records a camera beside the screen, the Mac's own or an iPhone, in a file of its own. You see yourself in a round
  picture on the desktop that you can drag from corner to corner, and that is not in the recording.
- Blood fills the picture while the camera starts. When it gives none, it says why and what to do about it.
- The picture steps aside before the pointer reaches it, and gets smaller while the view is zoomed in.
- A CAMERA panel in the editor: show or hide it, size, roundness, shadow, mirror, size in zooms, and what it does near
  the pointer. Drag it anywhere on the preview. Keep it all as your default.
- The panel with the zooms and the pointer is now called ZOOM.
- Move the recorder bar anywhere with its six dots. It stays there, and a double click on them sends it back.
- Microphones and cameras open beside the settings menu, with their whole names. The menu closes when you click outside the app.
- A recording that cannot start no longer leaves an empty folder behind.

## 0.2.0-alpha

- Records the sound of the Mac and a microphone, each on its own track, and mixes them into the video.
- Pauses a recording. The time it was held is in neither the picture nor the sound.
- A new recorder bar: a close button you can hit, switches for the microphone and the sound, and a menu for the save
  folder, the countdown and which microphone to use. It remembers all of them.
- Shows the open windows as pictures. Pointing at the real one still works.
- While recording: pause, start again and throw away, next to stop. The last two ask first.
- Says so when a microphone or the sound was asked for and could not be recorded.

## 0.1.2-alpha

- A zoom moves on both axes together, whatever the shape of the recording. When it was narrower or wider than the
  video, one axis used to wait for the other, and the camera turned a corner.

## 0.1.1-alpha

- Speaks up about a recording only when the picture visibly stopped, and says when. Single lost frames, which nobody
  sees, no longer raise a warning, and neither does a window that rests for a moment.
- Builds from source on a Mac that never had Blood's packages.

## 0.1.0-alpha

The first public version.

- Records a screen, a window or part of the screen, chosen by pointing at it.
- Turns bursts of clicks into zooms that follow the pointer, or that stay on a frame placed by hand.
- Smooths and redraws the pointer, with motion blur and a splash on each click.
- Tells you when the Mac could not keep up and a recording lost frames.
- Renders to H.265 or H.264, up to 4K, in 16:9, 1:1, 9:16 or the original shape.
- Updates itself from signed releases.
- Installs from a terminal or a disk image, and greets the first launch with a drop that becomes the bar.

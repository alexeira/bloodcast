# Changelog

## 0.6.0-alpha

- Backdrops of your own: pick an image for the backdrop, copied into the recording's folder so moving the original
  changes nothing. It fills the canvas without stretching, stays upright from its EXIF orientation, and is fitted to
  the canvas on every shape. Choose ground and ink colours for the patterns, or a plain solid, and original colours
  brings the pattern's own back. Images and colours undo with everything else.
- Click splashes get their own look and their own colour: Ring, Ripple, Pulse, Streaks or Splatter, up to four clicks
  at once. They sit as live tiles in the Pointer panel with OFF; the tile for the chosen kind plays while the panel is
  open, and the swatch above them opens the colour picker for the splash alone, apart from the backdrop's ink. A whole
  drag of the picker undoes in one step. The pointer presses in a little faster and its motion trail follows the
  shutter of motion blur, still with no trail at 0%. Ripple bends the picture under its outgoing crest while the
  centre stays calm, and Pulse adds a soft lens. Each drop keeps a small, soft shadow just under it. Old recordings
  keep their chosen kind and OFF, pointer settings and backdrops, and every click draws the new look.
- One amount for all zooms: new zooms take it, turning it sets every zoom, and a selected zoom still has its own amount.
- The right-hand panels live on a rail: Backdrop, Zoom, Pointer, Camera and Text. Selecting a zoom, a text, a caption,
  the camera picture or the recorded pointer opens the section it belongs to. Render settings open from a button at
  the top right, which shows the render's progress.
- A colour picker for every hex field: its swatch opens a saturation and brightness square, a hue bar, the current
  hex and the usual presets. Dragging shows the colour at once and undoes in one step; typing a hex still works, and
  grey, white or black keeps the hue you were on. Escape or a click outside closes it.
- Old recordings open with their own zooms, backdrops, pointer settings and splash choice; their click splashes
  draw the new look, and a recording without a live click and with the pointer still looks exactly as before.
- Crop the recorded picture: in Backdrop choose crop, then drag its frame on the picture or type its left, top, width and
  height. LOCK keeps the width and height in step, reset clears it and DONE keeps it. The pointer and its click splashes
  outside the crop hide; zooms stay and aim at the nearest visible edge; and the recording's own shape follows the crop,
  while Wide, Square and Tall stay as they are.
- Settings open in a sheet of their own from the gear in the bar or the editor, with General, Recording, Updates, About and licences; the version opens Updates, and a copy built from source says where releases are. Updates shows what it is doing: a daily look when automatic updates are off downloads nothing until you ask, automatic updates download in the background and install only when you quit or restart, downloads show progress and can be cancelled, and a bad signature, damaged download, read-only place or failed exchange leaves the copy you have whole. It never restarts on its own. What's new opens once after an update, at rest on Home and never before a first recording, with five small live things to try, the full changelog one click further, and the same place from About.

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

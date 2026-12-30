# Bloodcast for agents

Bloodcast records the screen and turns the recording into a finished video: zooms that follow the pointer, cuts,
speeds, texts, captions. This is how a program uses it without its interface. The same tools are commands of the
terminal, an MCP server and a local HTTP API, with the same names, arguments and answers.

This text is also `bloodcast guide`, the resource `bloodcast://guide` and `GET /`.

## Connect

On a Mac the program is `/Applications/Bloodcast.app/Contents/MacOS/Bloodcast`, and on Windows the `Bloodcast.exe` of its
folder. On Linux it is `bloodcast`, which the package puts in the PATH. In a terminal or a script of Windows use the
`bloodcast-cli.exe` beside it, which is the same program and one that they wait for. Below it is called `bloodcast`. To have that name in a Mac's terminal use a script: a symbolic link would not find the
fonts of the app.

```sh
printf '#!/bin/sh\nexec /Applications/Bloodcast.app/Contents/MacOS/Bloodcast "$@"\n' | sudo tee /usr/local/bin/bloodcast >/dev/null
sudo chmod +x /usr/local/bin/bloodcast
```

**MCP**, over standard input and output. The settings of the app have these with the path of that copy, under Agents:

```sh
claude mcp add --scope user bloodcast -- /Applications/Bloodcast.app/Contents/MacOS/Bloodcast mcp
codex mcp add bloodcast -- /Applications/Bloodcast.app/Contents/MacOS/Bloodcast mcp
gemini mcp add --scope user bloodcast /Applications/Bloodcast.app/Contents/MacOS/Bloodcast mcp
opencode mcp add --global bloodcast -- /Applications/Bloodcast.app/Contents/MacOS/Bloodcast mcp
```

Cursor (`~/.cursor/mcp.json`), Claude Desktop and most others take it as settings:

```json
{ "mcpServers": { "bloodcast": { "command": "/Applications/Bloodcast.app/Contents/MacOS/Bloodcast", "args": ["mcp"] } } }
```

An agent that was asked to connect itself does one of these for all its projects, tells the person to start it again if it
needs that to see the tools, and does not add `--allow-recording` on its own.

**Terminal.** The answer is JSON on the output; progress and errors go to the error output, with exit code 1. A command
that starts a job waits for its end. Hyphens and underscores are the same.

```sh
bloodcast list-recordings --limit 5
bloodcast preview-frame "2026-12-25 17.23.56 Display" --at 3.5
bloodcast edit-recording --json - < edits.json
bloodcast render-video --help
```

**HTTP**, for programs of this computer. `bloodcast serve` listens on `127.0.0.1:4777` (`--port` changes it) and writes its
address and a new token in `api.json`, in `~/Library/Application Support/Bloodcast`, `%APPDATA%\Bloodcast` or
`~/.config/bloodcast`.

```sh
note="$HOME/Library/Application Support/Bloodcast/api.json"
curl -s "$(jq -r .url "$note")/v1/tools/get_recording" \
  -H "Authorization: Bearer $(jq -r .token "$note")" -d '{"recording":"2026-12-25 17.23.56 Display"}'
```

`GET /v1/tools` lists the tools with their schemas, `POST /v1/tools/NAME` uses one, and `GET /openapi.json` describes it all.
A refusal is a 400 with `{"code":...,"message":...}`, and the message says what to do.

**Recording the screen** is off in both servers until the person starts them with `--allow-recording`. The system also
has to allow it: on a Mac the permission is that of the app that runs Bloodcast, such as the terminal or the agent.

## What to know

- **Times are seconds of the recording**, before any cut or speed. `video` in `get_recording` maps them: each piece goes
  from `start` to `end` of the recording and begins `at` seconds into the video.
- **Edits are safe.** They live in `cast.json`; the filmed files are never changed. A list of edits is applied whole or not
  at all, and an error says which one was refused and why.
- **`revision`** tells one state from another. Send back the one you read, and an edit decided on something that has
  changed since is refused instead of applied.
- **The editor may be open.** It takes up your changes within a second, and the person can undo them there. If both
  change the same recording at the same moment, the person's change stays.
- **Look at your work.** `preview_frame` shows the finished picture. In MCP it comes in the answer; elsewhere `file` says
  where it is.
- **Jobs belong to the session** that started them. When it ends, a recording is stopped and kept, and the rest is given up.
- **Ask first** before filming the screen, downloading a model or discarding a recording.

## Recipes

**Take out the silences.** `{"op": "remove_silences", "min": 0.8, "air": 0.15}` cuts every pause where
every sound track that is on is quiet, lasting `min` seconds or more, leaving `air` seconds on each side. The
microphone is quiet by the captions' words when there are any, else by its peaks; the computer's sound always by its
peaks. The threshold comes from each track's own noise floor and speech level, so quiet or loud recordings work alike.
Tracks that are off do not count. It refuses when there is no voice, when the sound is too even to tell pauses
apart, when the computer's sound holds every pause back, or when there are more pauses than the timeline can show.
`get_transcript` still lists the pauses between words, as one `cut` each:

```json
{"recording": "demo", "revision": "…", "edits": [{"op": "cut", "start": 4.4, "end": 6.9}, {"op": "cut", "start": 12.1, "end": 13.0}]}
```

**Cut by words.** `get_transcript` with `"words": true` gives every word with its time, each phrase's `first_word`, the `cut_words` already out of the video, and the `fillers` it would offer. Word indices run from 0 through all the caption words in order. `{"op": "cut_words", "from": 7, "to": 9}` cuts those words, reaching at most 0.25 s beyond the first and last word and less when a neighbour is nearer, with air at each end and snapped to the quietest nearby sound when peaks are read, never clipping the words that stay. Silence between words in one selection goes with them. `{"op": "restore_words", "from": 7, "to": 9}` brings back only the stretch of those words, splitting a longer cut and dropping slivers; a cut made for exactly those words goes whole. Neighbouring words in one range are cut as one stretch; the half-second and cut limits hold, and a refusal changes nothing.

**Remove filler words.** `{"op": "remove_fillers"}` cuts clear fillers such as um, uh, eh, ehm, em, mmm and uhm (and er in English) in the language the speech model heard, or one told apart among English, Spanish, Portuguese, French, German and Italian. Only English and Spanish clear fillers are chosen by default; other languages offer fillers unselected. `"optional": true` adds ambiguous words such as like, you know, este and bueno; `"repeats": true` adds a repeated neighbouring word such as the the. Words with an apostrophe such as 'em are never clear. The `fillers` in `get_transcript` list the same candidates first, with their kind and word range; if none are found it says speech models often leave fillers out rather than promising none are there.

**Speed up a wait** instead of cutting it: `{"op": "speed", "start": 20, "end": 41, "rate": 8, "sound": false}`.

**Point at something.** A zoom held on a place, and words over it:

```json
[{"op": "add_zoom", "start": 8, "end": 12, "scale": 2.2, "x": 0.75, "y": 0.3},
 {"op": "add_text", "words": "The new button", "start": 8.4, "end": 11.5, "style": {"y": 0.85, "size": 0.08}}]
```

**Dress it.** An image behind the recording, only its left half, and a splash of its own on each click:

```json
[{"op": "backdrop_image", "file": "/Users/me/Pictures/dunes.png"}, {"op": "crop", "width": 0.5},
 {"op": "look", "splash_kind": "Ripple", "splash_color": "#FFAA00"}]
```

**A vertical version.** `{"op": "look", "shape": "Tall"}`, look at a few frames, and `render_video` to a new `output`. The shape
stays in the recording: put it back afterwards if the person did not ask for it.

**From nothing to a video.** `list_sources`, `start_recording`, `stop_recording`, whose result names the recording, already
with a zoom for each burst of clicks. Then edit, look and render.
On Linux the system's dialog asks a person what to share as a recording starts: `get_job` says `waiting` until they answer.

## Tools

### get_status

*only reads*

The version, whether the screen may be recorded, the folder of the recordings and every job of this session.

### list_recordings

*only reads*

The recordings on this computer, newest first.

- `limit` (integer): How many, 20 unless said

### list_styles

*only reads*

The saved looks on this computer: each one's look, zoom amount, caption look and whether it has a backdrop image.

### save_style

Saves how a recording looks as a style of this computer: its look, zoom amount, caption look and its backdrop image. The name is new, is 1 to 32 characters, and names are unique ignoring case. Deleting a style stays with the person.

- `recording` (string, needed): Its name, as list_recordings gives it, or the path of its .cast folder
- `name` (string, needed): The name of the new style, 1 to 32 characters

### get_recording

*only reads*

Everything decided about a recording: its length, trim, cuts, zooms, texts, marks, tracks and look, the clicks in it (the first 200), and how the video maps to it. Read it before editing.

- `recording` (string, needed): Its name, as list_recordings gives it, or the path of its .cast folder

### get_transcript

*only reads*

The captions of a recording with their times and pauses between words, which are good places to cut. With words, each phrase gives its first_word and its words; cut_words lists the ranges already cut out and fillers previews what remove_fillers would cut. Needs write_captions first.

- `recording` (string, needed): Its name or the path of its .cast folder
- `words` (boolean): Give the times of each word too

### preview_frame

*only reads*

The finished picture at one moment of the recording, with its zoom, texts and captions, as a PNG. Look at it after an edit.

- `recording` (string, needed): Its name or the path of its .cast folder
- `at` (number, needed): Seconds of the recording. One that was cut shows the next moment kept
- `size` (integer): The short side in pixels, 720 unless said

### edit_recording

Changes the edits of a recording: all of the list, in order, or nothing if one is refused. The filmed files are never touched. Times are seconds of the recording, not of the video. An index is the one get_recording gives, and counts as the list stands when that edit's turn comes: remove from the last to the first. Each edit is an object with "op":
- trim {from?, to?}: where the video starts and ends
- cut {start, end}: takes a stretch out. restore {start, end}: brings back what was cut in it
- speed {start, end, rate 0.25-16, sound?}: rate 1 with sound is as recorded
- add_zoom {start, end, scale? 1.2-4, x?, y?}: follows the pointer unless x, y (0-1 of the recording) hold it on a point. change_zoom {index, start?, end?, scale?, x?, y?, follow?}, remove_zoom {index}, auto_zooms {scale?}: replaces all the zooms with one for each burst of clicks. zoom_amount {scale}: gives every zoom, and new ones, the same scale
- add_text {words, start, end, style?}, change_text {index, words?, start?, end?, style?}, remove_text {index}. style: {x, y (middle, 0-1 of the canvas), size 0.02-0.3, font Anton|Mono|MonoItalic|MonoBold|MonoCondensed|System, color "#RRGGBB", align Left|Centre|Right, wrap 0.2-1, opacity 0-1, shadow 0-1, animation Rise|Words|Cut, attached (moves with the zooms), box_color "#RRGGBB"|"none", box_opacity 0-1}
- caption_words {index, words}, remove_caption {index}, caption_style {font?, size? 0.03-0.14, color?, highlight? "#RRGGBB"|"none", box_color?, shadow? 0-1, group? Phrase|Few, y? 0-1, hidden?}
- look {shape? Wide|Square|Tall|Source, background? 0 void, 1 fluid, 2 halftone, 3 bone, 4 clot, 5 hatch, 6 solid (an answer says 7 when it is an image), ground? and ink? "#RRGGBB": the colours of the background, original_colors? true: puts its own back, padding? 0-0.2, radius? 0-0.06, shadow? 0-1, cursor? 1-4: the size of the pointer and of its splash, blur? 0-2, splash? true|false, splash_kind? Ring|Ripple|Pulse|Streaks|Splatter: what a click draws, splash_color? "#RRGGBB", camera_speed? 0.4-2.5, pointer_smoothing? 0.34-3, soft_start?}
- backdrop_image {file}: an image of this computer, by its whole path, as the background; it is copied into the recording
- crop {x, y, width, height}: the part of the picture that shows, 0-1 of the recording, given back as x, y, w, h; crop {} shows all of it. Zooms and clicks keep their places in the whole recording
- camera {on?, x? 0-1, y? 0-1, size? 0.12-0.6, round? 0-1, mirror?, in_zoom? 0.4-1, near? Aside|Fade|Stay, shadow? 0-1}: the picture of the person
- add_cover {kind? Blur|Pixels|Solid|Arrow|Box|Spotlight, x, y, start, end, width?, height?, strength? 0-1, to_x?, to_y?, color? "#RRGGBB", thickness? 0.002-0.03}: hides part of the picture, or points at it, for a stretch of the recording. Blur, Pixels and Solid use x, y, width and height (0-1 of the whole recording); Arrow runs from x, y to to_x, to_y (0-1, any direction); Box and Spotlight use x, y, width and height. color, for Solid, Arrow and Box, is brand red unless said and is refused for Spotlight; for Arrow and Box thickness is the line width as a share of the canvas short side; for Spotlight thickness is the softness of its edge and strength is how dark it gets (0.5 unless said). change_cover {index, kind?, x?, y?, width?, height?, start?, end?, strength?, to_x?, to_y?, color?, thickness?}, remove_cover {index}. At most 16 covers and 16 arrows, boxes and spotlights show at once, each counted apart
- track {kind Microphone|SystemAudio|Camera, enabled?, gain? 0-4}
- track_volume {kind Microphone|SystemAudio, start, end, gain? 0-4, sound?}: one track in one stretch, gain times the track's own volume; sound false silences it there, gain 1 with sound is as the rest of the track. The other tracks stay as they are
- remove_silences {min? 0.2-3, air? 0-0.5}: cuts every pause where every sound track that is on is quiet (the microphone by the captions' words when there are any, else by its peaks; the computer's sound always by its peaks) that lasts min seconds or more, leaving air seconds on each side
- shortcuts {on?, size? 0.025-0.09}: whether the recording's shortcuts show over the video, and their size; shortcut_visible {index, visible}: shows or hides one of them without removing it
- apply_style {name}: applies one of the saved styles by its name, with its look, zoom amount, caption look and backdrop image
- cut_words {from, to}, restore_words {from, to}: cuts or restores the words from through to - 1 of all the captions' words, as get_transcript numbers them. A cut reaches at most 0.25 s beyond the first and last selected word, less when a neighbour is nearer, with air at both ends and snapped to the quietest nearby sound when peaks are read, never clipping remaining words. Silence between selected words goes with them. restore_words brings back only the stretch of the selected words, splitting a longer cut and dropping slivers; a cut made for exactly those words goes whole. Both follow the half-second and cut limits
- remove_fillers {language? "en"|"es"|"pt"|"fr"|"de"|"it", optional? true|false, repeats? true|false}: cuts clear filler words (um, uh, eh and the like) in the caption language the model heard, or one detected among en, es, pt, fr, de and it. Only English and Spanish clear fillers are chosen by default; other languages are offered unselected and need optional. optional adds ambiguous words such as like, you know, este, bueno; repeats adds a repeated neighbouring word. Words with an apostrophe such as 'em are never clear. get_transcript lists the same fillers before any cut

- `recording` (string, needed): Its name or the path of its .cast folder
- `edits` (array, needed)
- `revision` (string): The revision the edits were decided on. If the recording has changed since, nothing is done

### write_captions

*starts a job*

Writes captions from the voice of a recording, on this computer. Needs a speech model: see list_models. Its job ends with the captions in the recording.

- `recording` (string, needed): Its name or the path of its .cast folder
- `model` (string): The id of a downloaded model. Without it, the one chosen in the settings, or the recommended one that is ready
- `language` (string): A code such as es, or auto
- `replace` (boolean): Write them again although the ones there were changed by hand

### render_video

*starts a job*

Renders the finished video beside the recording, over an earlier render of the same size, or to a new file: if one appears there during the render it is kept, and the answer's file says where the video went. One at a time. Gif writes a new .gif beside the recording, never over an existing file: size 480, 720 or 1080 and fps 10, 15, 20 or 25; it loops for ever and has no sound.

- `recording` (string, needed): Its name or the path of its .cast folder
- `size` (integer of 480, 720, 1080, 1440, 2160): The short side in pixels: 720, 1080, 1440 or 2160 for video, 1080 unless said; 480, 720 or 1080 for Gif, 720 unless said
- `fps` (integer of 10, 15, 20, 25, 30, 60, 120): Frames a second: 30, 60 or 120 for video, 60 unless said; 10, 15, 20 or 25 for Gif, 15 unless said
- `codec` (string of Hevc, H264, Gif): Hevc unless said. H264 plays in more places. Gif loops for ever and has no sound
- `output` (string): A new .mp4, or with Gif a .gif, file to write instead

### save_subtitles

Writes the captions as an .srt file in the video's time, beside the recording or to a new file. One that is there already is kept unless replace says otherwise.

- `recording` (string, needed): Its name or the path of its .cast folder
- `output` (string): A new .srt file to write instead
- `replace` (boolean): Write over the one beside the recording

### list_models

*only reads*

The speech models that captions can be written with, and which are on this computer.

### download_model

*starts a job*

Downloads a speech model from Hugging Face, from 80 to 580 MB. The only tool that connects to the internet: ask the person first.

- `model` (string, needed): Its id, as list_models gives it

### list_sources

*only reads, needs `--allow-recording` in a server*

The displays, windows, microphones and cameras that can be recorded now. On Linux there is only Screen and Window: a person picks which one in the system's dialog as the recording starts, so their ids choose nothing more.

### start_recording

*starts a job, needs `--allow-recording` in a server*

Starts filming a display, a window or an area at once, without a countdown or anything on screen that says so: tell the person before. Ends with stop_recording, after `seconds`, or when this session does, and is kept in all three. On Linux the system's own dialog first asks a person what to share, whatever id is given: the job says it is waiting until they answer, so do not record there with nobody at the computer.

- `display` (integer): Its id. The main display when no source is named
- `window` (integer): Its id, as list_sources gives it
- `area` (object): In points, from the top left of the main display
- `sound` (boolean): What the computer plays
- `microphone` (string): The id of a microphone, or default
- `camera` (string): The id of a camera, or default
- `seconds` (number): Stop by itself after this long
- `name` (string): What to call it

### pause_recording

*needs `--allow-recording` in a server*

Holds the recording under way, or goes on with it. Held time is in none of its files.

- `paused` (boolean, needed): true holds it, false goes on

### stop_recording

*needs `--allow-recording` in a server*

Ends the recording under way and keeps it, with a zoom for each burst of clicks. With discard it is deleted.

- `discard` (boolean): Delete it instead of keeping it. There is no way back

### get_job

*only reads*

How a job goes: running, paused, done, failed or cancelled, its progress from 0 to 1, and its result.

- `job` (string, needed)
- `wait` (number): Seconds to wait for its end, up to 30. Only MCP waits: over HTTP the answer comes at once, so ask again each second

### cancel_job

Gives up a render, a transcription or a download. A recording is ended with stop_recording instead.

- `job` (string, needed)


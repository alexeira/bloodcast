# Contributing

Bug reports, ideas and pull requests are welcome. This is an early alpha built on a pre-alpha language, so expect
things to move.

## Reporting a bug

Open an issue with what you did, what happened and what you expected. The version of the system, the chip or graphics card and the number
of displays matter more than they look: most of what breaks here depends on them.

**A recording shows your screen.** Look at every frame before attaching one, and prefer a recording made for the
report. The `cast.json` of a recording holds your pointer and clicks, and no picture.

## Proposing something

For anything larger than a fix, open an issue first, so nobody builds what will not be merged. These are what the
project weighs a change against:

- **Recording keeps up, and says when it could not.** Nothing runs on the frame queue that can wait. If the
  picture still stops long enough to be seen, the editor says when.
- **Rendering stays at the speed of the video encoder.** A change to `export.blood`, `gpu.blood` or `shader.blood`
  comes with its time before and after.
- **It stays native and small.** No web view, no Objective-C or Swift here, no dependency that neither Blood nor the system
  ships. On Linux that means PipeWire and GStreamer.
- **It stays on your computer.** No account and no telemetry. The look for updates and a speech model the user asks for
  are the only connections there will be. The local API only listens, on this computer, while someone runs it.

## Setting up

You need an Apple Silicon Mac with macOS 15 or later, Apple's command line tools (`xcode-select --install`) and
[Blood](https://github.com/anomalyco/blood). Any version of Blood will do: `package.blood` pins the one this project uses, and
Blood fetches it the first time.

```sh
scripts/check.sh                     # what CI runs, and on a Mac the tests that need one
blood build -o bloodcast && ./bloodcast
scripts/bundle.sh && open Bloodcast.app   # the real app, with its own permission
```

CI runs on Linux, where the tests that call macOS are left out, so run `scripts/check.sh` on a Mac before you open a pull request.

`scripts/bundle.sh` takes a signing identity as its argument, and signs ad hoc without one. Use `check.sh` rather than a bare
`blood check`, which also reports refusals that belong to the `objc` package.

Run from a terminal, the app uses the terminal's screen recording permission. The bundle asks for its own, and asks
again after each build: without a signing certificate macOS ties the permission to one exact build. Clear it, and allow it once more:

```sh
tccutil reset ScreenCapture dev.bloodcast.app
```

On Windows it also takes LLVM, PowerShell 7 and Visual Studio's C++ build tools. Then `scripts\windows-app.ps1` leaves the
app in `dist\windows`.

On Linux it also takes Clang 19 or later, CMake, patchelf and the development files that `scripts/linux.Dockerfile` lists, and
`sudo scripts/wgpu.sh`, which puts `libwgpu_native` where Blood looks for it. Then `scripts/linux-app.sh` leaves the app in
`dist/linux`, and `dist/linux/Bloodcast/install.sh` installs it for you alone. `scripts/linux-release.sh` does it in a container,
on an old Ubuntu, which is how what is published is built.

## Where everything is

It calls ScreenCaptureKit, AVFoundation and Metal directly, and their counterparts on Windows. Windows and text come from
Blood's `ui` package, which has Objective-C underneath. Every file shares the namespace `bloodcast`: folders sort the code
and mean nothing to the compiler. Tests sit beside what they test.

| Where | What |
|---|---|
| `src/motion.blood` | zooms, camera and pointer springs; pure and property tested |
| `src/project.blood` | a recording and its edits, on disk |
| `src/recording.blood`, `src/stage.blood` | what a recording holds, and where it lands on the canvas |
| `src/platform.blood` | everything the app asks of the system, and the entry point |
| `src/mac/` | the macOS side of it: capture, compositor, export, playback, updates |
| `src/win/` | the same for Windows, with Direct3D and Media Foundation |
| `src/linux/` | the same for Linux on Wayland, with the desktop portal, PipeWire, GStreamer and OpenGL, whose shaders are those of Windows |
| `src/camera.blood` | where the picture of the camera goes, and when it moves aside |
| `src/mac/living.blood` | the artery and the drop |
| `src/ui/` | the state, with a file for each thing the app does; then views, painting and loop |
| `docs/design.md` | the rules for controls and words in the interface |
| `src/lang.blood`, `src/spanish.blood` | the language of the interface, and its Spanish |
| `src/ui/tour.blood` | drives the real interface from a script, without showing a window |
| `src/agent/` | the tools for agents and scripts: `tools.blood` lists them, `pilot.blood` does them, and MCP, HTTP and the terminal carry them |
| `src/update.blood`, `scripts/release.sh` | signed updates, and how they are made |
| `install.sh`, `scripts/disk-image.sh` | the two ways to install it on a Mac; the first is for Linux too |
| `install.ps1`, `scripts/check-install.ps1` | the one line that installs it on Windows, and its check |
| `scripts/windows-app.ps1` | the app for Windows, in a zip |
| `scripts/linux-app.sh`, `assets/linux/` | the app for Linux, as a folder, a tar.gz and a deb, and what goes with it |
| `scripts/update-test-windows.ps1`, `scripts/update-test-linux.sh` | the updater, tried from end to end with a key and a feed of its own |

## Making a change

- `src/motion.blood` holds the movement and has no system calls, so most changes to
  how the camera feels can be tested there.
- A fix comes with a test that fails without it. Where the rule is "for any input", write a property test, and try it
  longer with `blood test --fuzz 20s -k "part of its name"`.
- A change to the interface comes with a picture before and after. `tour` makes them without touching your mouse:

  ```sh
  ./bloodcast tour "wait 1; click 246 749; wait 1; shot after.png" some.cast
  ```

- `scripts/measure.sh PROGRAM RECORDING.cast` times the renders of a program, and what it costs to have it open. On a Mac at rest, run it
  on the program before and after a change. `--record 10` films the screen for ten seconds too, and says which frames were lost.
- What an agent or a script can ask for is listed in `src/agent/tools.blood`, and the terminal, MCP, HTTP and the guide all
  follow from it. After changing it or the guide, `scripts/agent-guide.sh` writes `docs/agents.md` again.
- A new version changes `package.blood`, `VERSION` in `src/update.blood`, `CHANGELOG.md` and
  `site/src/words/changelog.es.md`. Then `scripts/news.sh` writes what the app tells of it in both languages.
- Comments say what the code cannot: a reason, a limit of the system, a workaround.

## The website

It is in `site/`, made with Astro, and everything runs on Bun. A pull request checks and builds it, and nothing publishes it on its own:

```sh
cd site && bun install
bun run dev         # see it while you change it
bun run check       # types and tests
bun run release     # publish what is committed
bun run releases    # what was published, and from which commit
bun run rollback    # go back to the one before, or to the ID you give
```

The version, the changelog and the guide for agents come from `CHANGELOG.md` and `docs/agents.md`, so a new version of the app needs
a release of the site too. The site has the changelog in Spanish as well, in `site/src/words/changelog.es.md`: add the version there, or
`bun run check` fails.

## Sending it

One subject for each pull request. Titles follow [Conventional Commits](https://www.conventionalcommits.org), such as
`fix: keep the drop on the visible part of a window`.

Help from an AI is fine. You answer for every line: read it, run it and be able to explain it.

By contributing you agree that your work is published under the project's [MIT licence](LICENSE).

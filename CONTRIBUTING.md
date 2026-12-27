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
- **It stays native and small.** No web view, no Objective-C or Swift here, no dependency that Blood does not ship.
- **It stays on your computer.** No account and no telemetry. The look for updates and a speech model the user asks for
  are the only connections there will be. The local API only listens, on this computer, while someone runs it.

## Setting up

You need an Apple Silicon Mac with macOS 15 or later, Apple's command line tools (`xcode-select --install`) and
[Blood](https://github.com/anomalyco/blood). Any version of Blood will do: `package.blood` pins the one this project uses, and
Blood fetches it the first time.

```sh
scripts/check.sh                     # what CI runs
blood build -o bloodcast && ./bloodcast
scripts/bundle.sh && open Bloodcast.app   # the real app, with its own permission
```

`scripts/bundle.sh` takes a signing identity as its argument, and signs ad hoc without one. Use `check.sh` rather than a bare
`blood check`, which also reports refusals that belong to the `objc` package.

Run from a terminal, the app uses the terminal's screen recording permission. The bundle asks for its own, and asks
again after each build; the README explains why.

## Making a change

- `README.md` says where everything is. `src/motion.blood` holds the movement and has no system calls, so most changes to
  how the camera feels can be tested there.
- A fix comes with a test that fails without it. Where the rule is "for any input", write a property test, and try it
  longer with `blood test --fuzz 20s -k "part of its name"`.
- A change to the interface comes with a picture before and after. `tour` makes them without touching your mouse:

  ```sh
  ./bloodcast tour "wait 1; click 246 749; wait 1; shot after.png" some.cast
  ```

- What an agent or a script can ask for is listed in `src/agent/tools.blood`, and the terminal, MCP, HTTP and the guide all
  follow from it. After changing it or the guide, `scripts/agent-guide.sh` writes `docs/agents.md` again.
- Comments say what the code cannot: a reason, a limit of the system, a workaround.

## Sending it

One subject for each pull request. Titles follow [Conventional Commits](https://www.conventionalcommits.org), such as
`fix: keep the drop on the visible part of a window`.

Help from an AI is fine. You answer for every line: read it, run it and be able to explain it.

By contributing you agree that your work is published under the project's [MIT licence](LICENSE).

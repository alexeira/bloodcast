# Security

Bloodcast can see your screen, so a mistake here matters. Please report it privately, through **Security → Report a
vulnerability** in this repository, and not in a public issue. Say what happens, how to repeat it, and the version or
commit. Only the latest version gets fixes.

## What it does with your data

- It records only between the countdown and the stop, and only what you pointed at.
- Recordings, pointer positions and clicks are plain files in `~/Movies/Bloodcast`. They are not encrypted.
- It never opens a network connection, and it does not read the keyboard: only its own shortcuts.

## Known limits

- Builds have no Apple certificate and are not notarized. Build it yourself, or trust whoever gave you the build.
- Opening a recording folder that someone else made runs their file through Apple's video decoder and this project's
  JSON reader. Treat it like any file from a stranger.
- It is written in Blood, whose ownership checker is itself pre-alpha, and it calls macOS through unsafe bindings.

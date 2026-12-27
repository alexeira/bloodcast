# Security

Bloodcast can see your screen, so a mistake here matters. Please report it privately, through **Security → Report a
vulnerability** in this repository, and not in a public issue. Say what happens, how to repeat it, and the version or
commit. Only the latest version gets fixes.

## What it does with your data

- The app records only between the countdown and the stop, and only what you pointed at.
- It opens the camera and the microphone only while their switches are on.
- Recordings, pointer positions and clicks are plain files in `~/Movies/Bloodcast`, `Videos\Bloodcast` on Windows, or the
  folder you choose. They are not encrypted.
- It does not read the keyboard: only its own shortcuts.
- The tools for agents and scripts exist only while you run them: the app opens no port and starts no server. `bloodcast mcp`
  talks only to the program that started it. `bloodcast serve` listens on 127.0.0.1, wants a token that is new each time and is
  kept in a file only you can read, and refuses web pages and other host names.
- An agent with these tools reads your recordings, sees frames of them, changes their edits, and writes new videos, subtitles
  and captions. What it reads goes wherever that agent sends it. It cannot delete a recording it did not just make.
- It can film the screen, and list your windows, only if you start the server with `--allow-recording`. That has no countdown and
  shows nothing of ours on the screen, so give it to agents you would let watch.
- The app you download fetches a small file from this repository's releases once a day, and the new version if you ask for
  it. GitHub sees that request like any download. Builds from source do not.
- When you ask for a speech model, it comes from huggingface.co and the storage it points to, over HTTPS, and is kept only
  if its size and SHA-256 are the expected ones. The request carries no account, cookie or identifier, but those servers
  see your address, as with any download. The voice is written down by a program beside the app that never connects.

## Updates

`scripts/release.sh` describes each version in `update.json`, with the size and SHA-256 of the download, and signs it with a P-256
key. The app holds the public half and checks, with Apple's Security framework, the signature, the size, the digest and
the code signature of what arrived. Then it exchanges both versions in one step, so a failure leaves the old one whole.
A version that is not newer is never installed.

On Windows the description is `update-windows.json`, signed with the same key and checked with the system's own BCrypt. The
files change places one by one, the program last. A failure puts back those already changed, and an exchange that was cut
short is undone the next time the app opens.

## Known limits

- Builds have no Apple certificate and are not notarized, and the one for Windows is not signed at all. Build it yourself,
  or trust whoever gave you the build.
- Opening a recording folder that someone else made runs their file through the system's video decoder and this project's
  JSON reader. Treat it like any file from a stranger.
- It is written in Blood, whose ownership checker is itself pre-alpha, and it calls macOS and Windows through unsafe bindings.

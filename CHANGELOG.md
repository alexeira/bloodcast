# Changelog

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

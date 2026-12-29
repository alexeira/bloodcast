# Controls

These are the rules for anyone who adds a control to Bloodcast. `src/ui/ink.blood` and
`src/ui/controls.blood` hold the shared pieces; use them and do not draw a new one.

## Colour

- Red (`EMBER`/`RED`) on a word or icon means **on or chosen**. Nothing else is written in red.
- A stamped red button is a button, and keeps its ground.
- Hover brightens: links and labels turn `WHITE`, chosen words turn `GLOW`.
- Never add an underline or a new background on hover.
- What cannot be used now is `FAINT`, shows the arrow pointer, and does nothing.
- Labels are `SOFT`, values `DIM`, notes `MUTED`.
- Links are `LINK` at rest and `WHITE` under the pointer. They must read differently from a label.

## One control for each decision

| Decision | Use | Shared piece |
|---|---|---|
| On or off | A switch at the right end of its row; the whole row presses it | `toggle_row` (note optional) |
| One of 2 to 5 | Words in a row, the chosen one red | `tab` |
| One of 6 or more, or a list that can grow | The chosen name and a chevron; a list with a red dot on the chosen | `drop_row` and `draw_open_list` |
| An amount | Hatched bar with its value | `dial` |
| An exact number | A field (crop only) | `draw_field` |
| A colour | Presets, swatch and hex | `draw_colours` |
| A search | A field with a magnifier and a hint; with text, how many match and a button that clears it. `Escape` clears, then closes | `search_field` |
| The main action of a panel | One stamped red button at most, besides RENDER | `stamp_button` |
| Any other action | A word in the link tone | `link` |
| A thing of the recording in a list | Time or number, name, and what can be done at the right | `item_row` |
| Remove | The link `Remove`, last, at the right; where it cannot be undone it asks `Sure?` in the same place | `remove_link` |

A panel has one ground with the key `GROUND` and the shade around it has key `SHADE`, so the
pointer stays an arrow over them. Store the one open list in `State.list`.

## Words

- Labels, links, notes, list items and names of kinds: first letter in capital, the rest as in a
  sentence: `Pointer smoothing`, `Add an arrow here`, `Shortest pause`. Never change a name the
  user wrote. Units stay as they are: `0.8 s`, `2.0×`.
- Options of a row of words, panel titles, rail labels and stamped buttons keep capitals.
- Notes and sentences: capital at the start and a full stop at the end.
- One word for one thing: `Remove` (never delete), `Cancel`, `Close`, `Download`, `Search`,
  `Rename`. `Trash` stays for recordings, because that is where they go.
- Use `↗` only on what opens outside the app.
- The interface speaks English and Spanish. A fixed text is written in English where it is used, inside
  `lang.say`, and its Spanish goes in `src/spanish.blood`: neutral, `tú`, short. A sentence with a name or a
  number is written once for each language, in a `match`; never put one together from pieces. Messages that
  agents hear too stay in English where they are made, and the interface translates them as it shows them.
  `scripts/check.sh` fails on a text with no Spanish.

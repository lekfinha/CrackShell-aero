Standalone checks for logic that's awkward to eyeball in a running shell.

Each file is plain node, no framework, no runner:

    TZ=America/Santiago node checks/countdown-days.js
    node checks/timetab-order.js

- `countdown-days.js` — the day arithmetic in `widgets/Countdown.qml`. The
  naive form (subtract two local midnights) is off by one across Chile's
  September DST start, which is the whole reason that expression normalises
  through `Date.UTC`.
- `odometer-roll.js` — which way a drum turns in `widgets/Odometer.qml`
  and whether the cell it lands on is on the strip. It caught two real bugs
  before the widget ever ran: a five-place jump scrolling three cells off
  the end of a twelve-cell strip, and then the over-correction that fixed
  that by turning the long way round.
- `displays-layout.js` — the decisions `services/Displays.qml` makes about
  restoring a saved monitor layout: when to re-apply it, when to rescue a
  machine that just lost the screen it was using, and when to keep its hands
  off. This is the logic you cannot safely try by hand, because getting it
  wrong means no usable display and no way to click the mistake away.
- `timetab-order.js` — the slot and reordering maths behind the Time tab's
  draggable modules. The gesture has to be felt, but the arithmetic under it
  is what silently drops, duplicates or stacks a module.
- `superproductivity.js` — which file `services/SuperProductivity.qml` reads
  and what it makes of it. The two sources have different shapes (the live
  sync file nests the model under `state` and prefixes the whole thing with
  `pf_2__`; the backups put it at the top level), neither is written
  atomically, and none of it is visible from the running shell — so the
  source-picking, the today/overdue boundary and the "truncated file must
  not throw" guarantee are all checked here instead.
- `nyanpick.js` — which Nyan pack a cover's colour gets.
- `nyanimport.py` — a Nyan pack comes out of its zip with the right sizes.
- `equalizer.py` — tones through the equaliser in a PipeWire of its own,
  measured on the other side.
- `mining.py` — the mine only ever clicks on the game.
- `iconset.sh` — every icon the shell names exists on disk.

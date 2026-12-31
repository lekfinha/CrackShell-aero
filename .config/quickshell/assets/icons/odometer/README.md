Odometer drum art, rendered from Wikimedia Commons "Odometer 0-9.svg" by
User:Bookandcoffee — **public domain**, no attribution required.

Each source SVG is a full drum tile, not just a glyph: a stack of rects with
vertical gradients giving the cylinder its shading, plus the digit as a path.

`strip.png` is the ten of them stacked in the order

    5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4

Twenty cells for ten digits — two full turns — so the drum can always take
the short way round: it is never more than five places from where it needs
to be, and five places either side of 0-9 is exactly what these cells
cover. Odometer.qml indexes digit N at cell N+5.

One spare cell at each end (twelve in total) looks sufficient and isn't: a
jump of five from 0 to 6 resolves to position -4, three cells past the end,
and renders blank. `checks/odometer-roll.js` is that bug.

Rebuild it with `build-strip.sh` from the scratch directory the SVGs were
downloaded into. Commons rate-limits hard (HTTP 429 with retry-after: 600),
so fetch the sources slowly and honour the header.

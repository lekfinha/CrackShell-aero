#!/usr/bin/env bash
# Builds the odometer drum strip from the ten Commons SVGs.
#
# Order is 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 — twenty cells for ten
# digits, two full turns, so a drum can always take the short way round: it
# is never more than five places from where it needs to be, and five either
# side of 0-9 is exactly what these cells cover.
#
# The SVGs come from Wikimedia Commons, which rate-limits hard (429 with
# retry-after: 600). Fetch them slowly and honour the header.
set -e
cd "$(dirname "$0")"
OUT=$(cd "$(dirname "$0")" && pwd)

for n in 0 1 2 3 4 5 6 7 8 9; do
  head -c 20 "d$n.svg" | grep -q "xml\|svg" || { echo "falta d$n.svg"; exit 1; }
  rsvg-convert -h 200 "d$n.svg" -o "c$n.png"
done

magick c5.png c6.png c7.png c8.png c9.png c0.png c1.png c2.png c3.png c4.png c5.png c6.png c7.png c8.png c9.png c0.png c1.png c2.png c3.png c4.png \
  -append "$OUT/drums.png"
identify -format "strip: %wx%h (20 celdas de %w x $(( $(identify -format '%h' "$OUT/drums.png") / 20 )))\n" "$OUT/drums.png"

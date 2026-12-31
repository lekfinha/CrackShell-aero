#!/bin/sh
# Every path IconSet.qml maps to must exist, and so must every bundled icon
# name used as a literal in the shell. A missing one just draws nothing.
cd "$(dirname "$0")/.." || exit 1
bad=0
for f in $(grep -oE '"[0-9]+x[0-9]+/[^"]+"' config/IconSet.qml | tr -d '"'); do
    [ -f "/usr/share/icons/oxygen/base/$f.png" ] || { echo "oxygen: $f"; bad=1; }
done
for f in $(grep -oE '"(windows|media/aero)/[^"]+\.png"' config/IconSet.qml | tr -d '"'); do
    [ -f "assets/icons/$f" ] || { echo "windows: $f"; bad=1; }
done
for f in $(grep -rhoE '"(actions|battery|bluetooth|common|display|hardware|media|network|notifications|power|search)/[a-z0-9-]+"' --include=*.qml --exclude=IconSet.qml . | grep -v '^"media/aero"' | tr -d '"' | sort -u); do
    [ -f "assets/icons/$f.svg" ] || { echo "bundled: $f"; bad=1; }
    grep -q "\"$f\":" config/IconSet.qml || echo "still flat: $f"
done
[ $bad = 0 ] && echo ok
exit $bad

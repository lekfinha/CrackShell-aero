#!/bin/sh
# Brings the shell back without a terminal, and guarantees exactly one
# instance afterwards.
#
# "Kill them all" rather than `qs kill` on purpose. A crashed quickshell
# leaves its coredump-reporter process behind, and a half-dead one ignores
# the IPC kill entirely — so pressing this key used to be able to ADD an
# instance instead of replacing it, which is how three bars ended up
# stacked on screen. SIGTERM first so it can drop its layer surfaces
# cleanly, SIGKILL for whatever is still standing.
#
# The wait is so the new instance doesn't race the old one for the
# layer-shell surfaces and the IPC socket; without it you get two bars for
# a moment, or none.
set -eu

pkill -x qs 2>/dev/null || true

i=0
while pgrep -x qs >/dev/null 2>&1 && [ "$i" -lt 30 ]; do
	sleep 0.1
	i=$((i + 1))
done

# Anything that outlived SIGTERM, including the crash reporter dialog.
pkill -9 -x qs 2>/dev/null || true
pkill -9 -f 'quickshell --crash' 2>/dev/null || true
sleep 0.3

exec qs -d

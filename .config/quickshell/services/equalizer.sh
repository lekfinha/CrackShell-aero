#!/bin/sh
# equalizer.sh on <config> <props> | off
#
# The filter runs as a transient user unit rather than as the shell's child:
# restarting the shell doesn't interrupt the music, and the unit's name is
# what guarantees there's never a second one stacked on the first.
unit=crackshell-eq
conf="$XDG_RUNTIME_DIR/$unit.conf"

if [ "$1" = off ]; then
    systemctl --user stop $unit 2>/dev/null
    exit 0
fi

# One started by a version without the tone knobs can't be told about them.
[ -f "$conf" ] && ! grep -q "name = bass " "$conf" && systemctl --user stop $unit 2>/dev/null

# Always on disk as well, so a restart of the unit comes back as it was.
printf %s "$2" > "$conf.tmp" && mv "$conf.tmp" "$conf" || exit 1

if ! systemctl --user is-active -q $unit; then
    exec systemd-run --user -q --collect --unit=$unit --description="CrackShell EQ" \
        -p Restart=on-failure -p RestartSec=1 pipewire -c "$conf"
fi

# Just started, the node takes a moment to show up.
for _ in 1 2 3 4 5 6 7 8 9 10; do
    pw-cli set-param crackshell_eq Props "$3" 2>&1 | grep -qi error || exit 0
    sleep 0.1
done
exit 1

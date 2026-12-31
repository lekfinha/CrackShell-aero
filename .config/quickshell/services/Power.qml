pragma Singleton

import Quickshell

// No UI, just fire-and-forget system actions — matches services/ convention.
// Each function is a thin wrapper around Quickshell.execDetached so callers
// (PowerOverlay, keybinds, anything else) never touch process management.
//
// Assumptions baked in below — swap these if your setup differs:
//   - shutdown/reboot/suspend/hibernate: systemd (systemctl)
//   - lock: loginctl lock-session, which relies on a session-lock handler
//     (hyprlock, swaylock-plugin, etc.) listening for the logind Lock signal.
//     If you're not running one of those, this call will do nothing visible.
//   - logout: Hyprland-specific, same category of compromise as the
//     Hyprland-only bits already noted elsewhere in this shell (see
//     DismissablePopup's known limitation). Swap for your compositor's
//     equivalent (e.g. `swaymsg exit` on Sway).
Singleton {
    function shutdown() {
        Quickshell.execDetached(["systemctl", "poweroff"]);
    }

    function reboot() {
        Quickshell.execDetached(["systemctl", "reboot"]);
    }

    function suspend() {
        Quickshell.execDetached(["systemctl", "suspend"]);
    }

    function hibernate() {
        Quickshell.execDetached(["systemctl", "hibernate"]);
    }

    function lock() {
        Quickshell.execDetached(["loginctl", "lock-session", Quickshell.env("XDG_SESSION_ID") || ""]);
    }

    // This Hyprland is the Lua fork, whose dispatch takes a Lua call rather
    // than a dispatcher name: plain `dispatch exit` answers "expected a
    // dispatcher (e.g. hl.dsp.window.close()) or a lua function" and does
    // nothing, which is exactly how this looked from the menu. Same form the
    // fork's own SUPER+M binding uses.
    //
    // Not `loginctl terminate-session` either — that tears the session down
    // under SDDM instead of handing control back to it, which left a black
    // screen.
    function logout() {
        Quickshell.execDetached(["hyprctl", "dispatch", "hl.dsp.exit()"]);
    }
}

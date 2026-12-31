// The decisions reassertLayout() makes in services/Displays.qml: when to
// re-apply the saved layout, when to rescue a machine that just lost the
// screen it was using, and when to keep its hands off.
//
//     node checks/displays-layout.js
//
// This is the logic you cannot safely try by hand, because getting it wrong
// means no usable display and no way to click the mistake away.

// Mirrors reassertLayout. Returns what it would do, rather than doing it.
function decide(saved, lastApplied, liveMonitors, awaitingConfirm) {
  if (awaitingConfirm) return { action: "none", why: "trial pending" };

  const target = saved.length > 0 ? saved : lastApplied;
  if (!target) return { action: "none", why: "nothing to restore" };

  const present = {};
  for (const m of liveMonitors) present[m.name] = true;

  const wantedOn = target.filter(m => !m.disabled);
  const wantedOff = target.filter(m => m.disabled);

  if (wantedOn.length > 0 && !wantedOn.some(m => present[m.output])) {
    const rescue = wantedOff
      .filter(m => { const live = liveMonitors.find(l => l.name === m.output); return live && live.disabled; })
      .map(m => ({ output: m.output, disabled: false }));
    return rescue.length > 0
      ? { action: "rescue", outputs: rescue.map(r => r.output) }
      : { action: "none", why: "nothing present to rescue" };
  }

  if (wantedOff.length === 0) return { action: "none", why: "nothing should be off" };
  if (!wantedOn.every(m => present[m.output])) return { action: "none", why: "dock incomplete" };

  const drifted = target.some(m => {
    const live = liveMonitors.find(l => l.name === m.output);
    return live && !!live.disabled !== !!m.disabled;
  });
  return drifted ? { action: "apply", outputs: target.map(m => m.output) } : { action: "none", why: "already correct" };
}

const docked = [
  { output: "HDMI-A-2", disabled: false },
  { output: "eDP-1", disabled: true }
];

let bad = 0;
const check = (name, got, want) => {
  const ok = JSON.stringify(got) === JSON.stringify(want);
  if (!ok) bad++;
  console.log(`${ok ? "ok  " : "FAIL"} ${name}: ${JSON.stringify(got)}${ok ? "" : ` want ${JSON.stringify(want)}`}`);
};

// Just logged in, docked, and Hyprland left the laptop panel on because the
// external wasn't enumerated when it read its config. This is the bug the
// whole thing exists for.
check("login docked, laptop still on -> re-apply",
      decide(docked, null, [{ name: "HDMI-A-2", disabled: false }, { name: "eDP-1", disabled: false }], false).action,
      "apply");

check("login docked, already correct -> leave alone",
      decide(docked, null, [{ name: "HDMI-A-2", disabled: false }, { name: "eDP-1", disabled: true }], false).action,
      "none");

// Undocked with the laptop panel switched off: the dangerous one.
check("undocked -> rescue the laptop panel",
      decide(docked, docked, [{ name: "eDP-1", disabled: true }], false),
      { action: "rescue", outputs: ["eDP-1"] });

// Re-docked after that rescue. lastApplied now says the laptop is on, but
// the saved layout is what should win.
const afterRescue = [{ output: "eDP-1", disabled: false }];
check("re-docked after a rescue -> restore the saved layout",
      decide(docked, afterRescue, [{ name: "HDMI-A-2", disabled: false }, { name: "eDP-1", disabled: false }], false),
      { action: "apply", outputs: ["HDMI-A-2", "eDP-1"] });

// Only the laptop is here and the external is gone: that is an undock, even
// though the panel is already on — so there is nothing to rescue.
check("undocked with the panel already on -> nothing to rescue",
      decide(docked, docked, [{ name: "eDP-1", disabled: false }], false),
      { action: "none", why: "nothing present to rescue" });

// A genuine part-way dock: a three-screen layout with one of its two
// wanted-on outputs still missing. Re-applying here would switch the laptop
// off before its replacement is up.
const triple = [
  { output: "HDMI-A-2", disabled: false },
  { output: "DP-1", disabled: false },
  { output: "eDP-1", disabled: true }
];
check("dock incomplete -> wait",
      decide(triple, triple, [{ name: "HDMI-A-2", disabled: false }, { name: "eDP-1", disabled: false }], false).action,
      "none");

// A trial is pending: the watchdog must not fight the user.
check("trial pending -> hands off",
      decide(docked, docked, [{ name: "eDP-1", disabled: true }], true).action,
      "none");

// Nothing saved and nothing applied: a fresh install has no opinion.
check("no layout at all -> do nothing", decide([], null, [{ name: "eDP-1" }], false).action, "none");

// A layout with nothing disabled never needs reasserting.
check("all-on layout -> nothing to do",
      decide([{ output: "eDP-1", disabled: false }], null, [{ name: "eDP-1", disabled: false }], false).action,
      "none");

// The invariant that matters: whatever happens, this never leaves every
// present monitor disabled.
const scenarios = [[["HDMI-A-2"], ["eDP-1"]], [["eDP-1"], []], [[], ["eDP-1"]], [["HDMI-A-2", "eDP-1"], []]];
for (const [on, off] of scenarios) {
  const live = [...on.map(n => ({ name: n, disabled: false })), ...off.map(n => ({ name: n, disabled: true }))];
  if (live.length === 0) continue;
  const d = decide(docked, docked, live, false);
  const stillAllOff = live.every(m => m.disabled) && d.action !== "rescue";
  if (stillAllOff) {
    console.log(`FAIL every screen off and no rescue for ${JSON.stringify(live.map(l => l.name))}`);
    bad++;
  }
}
console.log(bad ? `\n${bad} fallos` : "\ntodo ok");

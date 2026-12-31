// Same expression as Countdown.qml's daysLeft, exercised across Chile's DST
// switches (first Sunday of September / first Sunday of April).
function daysLeft(nowStr, target) {
  const parts = target.split("-");
  const now = new Date(nowStr);
  const today = Date.UTC(now.getFullYear(), now.getMonth(), now.getDate());
  const then  = Date.UTC(+parts[0], +parts[1] - 1, +parts[2]);
  return Math.round((then - today) / 86400000);
}
// naive version, for contrast
function naive(nowStr, target) {
  const now = new Date(nowStr); now.setHours(0,0,0,0);
  return Math.floor((new Date(target + "T00:00:00") - now) / 86400000);
}
const cases = [
  ["2026-09-01T10:00:00", "2026-09-11", 10],  // spans DST start
  ["2026-04-01T10:00:00", "2026-04-11", 10],  // spans DST end
  ["2026-12-17T23:59:00", "2026-12-18", 1],
  ["2026-12-17T00:01:00", "2026-12-17", 0],
  ["2026-12-17T10:00:00", "2026-12-10", -7],
  ["2026-12-17T10:00:00", "2027-01-01", 15],
];
let bad = 0;
for (const [now, t, want] of cases) {
  const got = daysLeft(now, t), n = naive(now, t);
  const ok = got === want;
  if (!ok) bad++;
  console.log(`${ok ? "ok  " : "FAIL"} ${now} -> ${t}  utc=${got} want=${want}  (naive=${n})`);
}
console.log(bad ? `${bad} fallos` : "todo ok");

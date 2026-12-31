// The wrap logic behind widgets/Odometer.qml: which way a drum turns when
// the digit changes, and that the cell it lands on is inside the strip.
//
//     node checks/odometer-roll.js
//
// The strip is 5 6 7 8 9 0 1 2 3 4 5 6 7 8 9 0 1 2 3 4 — twenty cells for
// ten digits, two full turns — so digit N lives at cell N+5 and a position
// anywhere in -5..14 is still on it. Twelve cells (one spare each end) was
// the first attempt and it put a five-place jump off the end.

const CELLS = 20;

// Mirrors Drum.onDigitChanged.
function targetFor(position, digit) {
  let target = digit;
  if (target < position - 5) target += 10;
  else if (target > position + 5) target -= 10;
  return target;
}

// Mirrors the settle Timer.
const normalise = position => ((position % 10) + 10) % 10;

const cellOf = position => position + 5;

let bad = 0;
const check = (name, got, want) => {
  const ok = JSON.stringify(got) === JSON.stringify(want);
  if (!ok) bad++;
  console.log(`${ok ? "ok  " : "FAIL"} ${name}: ${JSON.stringify(got)}${ok ? "" : ` want ${JSON.stringify(want)}`}`);
};

// Ordinary steps don't wrap.
check("3 -> 4", targetFor(3, 4), 4);
check("4 -> 3", targetFor(4, 3), 3);

// Rolling over keeps turning forward instead of unwinding eight numbers.
check("9 -> 0 goes to 10, not back to 0", targetFor(9, 0), 10);
check("8 -> 0 also rolls forward", targetFor(8, 0), 10);
// ...and backwards does the same in reverse.
check("0 -> 9 goes to -1", targetFor(0, 9), -1);
check("1 -> 9 also rolls back", targetFor(1, 9), -1);

// A big jump goes direct. Resolving it to the "nearest" representation is
// what put the drum off the end of the strip: 0 -> 6 came out as -4.
check("0 -> 6 rolls backwards to -4", targetFor(0, 6), -4);
check("9 -> 3 rolls forwards to 13", targetFor(9, 3), 13);

// After settling, every overshoot comes back into range.
check("10 settles to 0", normalise(10), 0);
check("-1 settles to 9", normalise(-1), 9);
check("12 settles to 2", normalise(12), 2);
check("-3 settles to 7", normalise(-3), 7);

// The invariant that matters: from any digit to any digit, the drum never
// turns more than five places, always lands on the digit asked for, and
// never scrolls off the strip.
for (let from = 0; from <= 9; from++) {
  for (let to = 0; to <= 9; to++) {
    const target = targetFor(from, to);
    const distance = Math.abs(target - from);
    const cell = cellOf(target);
    if (distance > 5) {
      console.log(`FAIL ${from} -> ${to} turns ${distance} places, the long way`);
      bad++;
    }
    if (normalise(target) !== to) {
      console.log(`FAIL ${from} -> ${to} lands on ${normalise(target)}`);
      bad++;
    }
    if (cell < 0 || cell > CELLS - 1) {
      console.log(`FAIL ${from} -> ${to} scrolls to cell ${cell}, off a ${CELLS}-cell strip`);
      bad++;
    }
  }
}
console.log(bad ? `\n${bad} fallos` : "\ntodo ok");

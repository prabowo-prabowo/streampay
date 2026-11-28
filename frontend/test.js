// StreamPay frontend tests — node, no DOM.
// vesting.js must match contracts/src/StreamPay.sol exactly.
const assert = require("assert");
const { linearVested, vestedAmount, claimable } = require("./vesting.js");

const DAY = 86400;
const START = 1_700_000_000;
const TOTAL = 1_200_000_000; // 1200 tUSD8
const LINEAR = 900_000_000; // 1200 - 300 milestones
const CLIFF = 7 * DAY;
const DURATION = 30 * DAY;

function stream(over = {}) {
  return {
    total: TOTAL,
    linearTotal: LINEAR,
    start: START,
    cliffSeconds: CLIFF,
    durationSeconds: DURATION,
    milestones: [
      { amount: 200_000_000, approved: false },
      { amount: 100_000_000, approved: false },
    ],
    claimed: 0,
    cancelled: false,
    vestedAtCancel: 0,
    ...over,
  };
}

let pass = 0;
function check(name, fn) {
  fn();
  pass++;
  console.log("PASS", name);
}

// 1. Linear: 0 before cliff, half at midpoint, full at end, capped after.
check("linear vesting", () => {
  assert.strictEqual(linearVested(LINEAR, START, CLIFF, DURATION, START), 0);
  assert.strictEqual(linearVested(LINEAR, START, CLIFF, DURATION, START + CLIFF - 1), 0);
  assert.strictEqual(linearVested(LINEAR, START, CLIFF, DURATION, START + CLIFF), 0);
  assert.strictEqual(
    linearVested(LINEAR, START, CLIFF, DURATION, START + CLIFF + DURATION / 2), 450_000_000
  );
  assert.strictEqual(linearVested(LINEAR, START, CLIFF, DURATION, START + CLIFF + DURATION), LINEAR);
  assert.strictEqual(
    linearVested(LINEAR, START, CLIFF, DURATION, START + CLIFF + DURATION + 365 * DAY), LINEAR
  );
});

// 2. Milestone approved before the cliff vests immediately.
check("milestone early release", () => {
  const s = stream();
  assert.strictEqual(vestedAmount(s, START), 0);
  s.milestones[0].approved = true;
  assert.strictEqual(vestedAmount(s, START), 200_000_000);
  s.milestones[1].approved = true;
  assert.strictEqual(vestedAmount(s, START), 300_000_000);
});

// 3. Vested never exceeds total (all milestones + full linear).
check("vested capped at total", () => {
  const s = stream();
  s.milestones[0].approved = true;
  s.milestones[1].approved = true;
  assert.strictEqual(vestedAmount(s, START + CLIFF + DURATION + 365 * DAY), TOTAL);
});

// 4. Claimable = vested - claimed, floored at 0.
check("claimable", () => {
  const s = stream({ claimed: 100_000_000 });
  s.milestones[0].approved = true;
  assert.strictEqual(claimable(s, START), 100_000_000);
  s.claimed = 200_000_000;
  assert.strictEqual(claimable(s, START), 0);
});

// 5. Cancel freezes vested at the snapshot.
check("cancel freeze", () => {
  const s = stream({ cancelled: true, vestedAtCancel: 650_000_000 });
  assert.strictEqual(vestedAmount(s, START + CLIFF + DURATION + 365 * DAY), 650_000_000);
});

// 6. Full lifecycle numbers (same as contracts/test/StreamPay.t.sol).
check("full lifecycle", () => {
  const s = stream();
  assert.strictEqual(vestedAmount(s, START + 10 * DAY), 90_000_000); // 900M * 3/30
  s.claimed = 90_000_000;
  s.milestones[0].approved = true;
  assert.strictEqual(claimable(s, START + 10 * DAY), 200_000_000);
  s.claimed = 290_000_000;
  assert.strictEqual(vestedAmount(s, START + 20 * DAY), 590_000_000); // 390M + 200M
  // Cancel at day 20: refund = total - vested = 610M (contract invariant).
  assert.strictEqual(s.total - vestedAmount(s, START + 20 * DAY), 610_000_000);
});

console.log(`---\n${pass}/6 checks PASS (vesting.js == StreamPay.sol)`);

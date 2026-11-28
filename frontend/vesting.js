// StreamPay vesting math — pure functions mirroring StreamPay._vested.
// No dependencies; used by the browser demo (app.js) and by node test.js.
// Amounts are plain JS numbers (token smallest units; demo amounts are
// far below 2^53). Times are unix seconds.

function linearVested(linearTotal, start, cliffSeconds, durationSeconds, now) {
  const vestStart = start + cliffSeconds;
  if (now < vestStart) return 0;
  const elapsed = now - vestStart;
  if (elapsed >= durationSeconds) return linearTotal;
  return Math.floor((linearTotal * elapsed) / durationSeconds);
}

// stream: { total, linearTotal, start, cliffSeconds, durationSeconds,
//   milestones: [{amount, approved}], cancelled, vestedAtCancel }
function vestedAmount(stream, now) {
  if (stream.cancelled) return stream.vestedAtCancel;
  const linear = linearVested(
    stream.linearTotal, stream.start, stream.cliffSeconds, stream.durationSeconds, now
  );
  let approved = 0;
  for (const m of stream.milestones) if (m.approved) approved += m.amount;
  const vested = linear + approved;
  return vested > stream.total ? stream.total : vested;
}

function claimable(stream, now) {
  const v = vestedAmount(stream, now);
  return v > stream.claimed ? v - stream.claimed : 0;
}

// Whole days of linear vesting elapsed (for the progress bar).
function linearProgress(stream, now) {
  const vestStart = stream.start + stream.cliffSeconds;
  if (now < vestStart) return 0;
  const elapsed = now - vestStart;
  if (elapsed >= stream.durationSeconds) return 1;
  return elapsed / stream.durationSeconds;
}

if (typeof module !== "undefined") {
  module.exports = { linearVested, vestedAmount, claimable, linearProgress };
}

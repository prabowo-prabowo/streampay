# StreamPay — milestone-gated payroll streaming on Aevum

**Aevum Builder Challenge #1 (QDay)** — track: **Payroll and Vesting**.
Deadline: **11 Dec 2026, 08:00 UTC (15:00 WIB)**. Demo Day: **15 Dec 2026, 06:00 UTC (13:00 WIB)** — top 5 present live (pre-recorded video does not count).

## The product

Gig workers and DAO contributors are usually paid in one lump sum at the
end — or not at all. StreamPay turns a gig's pay into a **stream**: the
employer funds once in tUSD8, the pay vests linearly after a cliff, and
the employer can release **milestone chunks early** by approving them.
The worker claims vested pay at any time (pull). The employer can cancel:
unvested funds return, vested pay stays claimable.

```
createStream(worker, total, cliff, duration, milestones[], dailyCap)
  -> approveMilestone(i)      // milestone amount vests immediately
  -> claim(amount)             // worker pulls vested pay, any time
  -> cancel()                  // employer: unvested back, vested frozen
```

## Vesting math

- Linear: 0 before `start + cliff`, then `linearTotal * elapsed /
  duration`, capped at `linearTotal` (`linearTotal = total -
  sum(milestones)`).
- Milestones are a carve-out of `total`; approving one moves its amount
  into "vested now". `vested = min(total, linear + approved)`.
- A milestone approved before the cliff still pays — it is an explicit
  employer approval, not time-based vesting.

## Safety controls

These are the on-chain half of QDay's agent-wallet story (session-scoped
wallets with spending limits, live on Aevum Testnet) — enforced natively
here, so the contract itself is the guardrail:

- **Daily spend cap** — at most `dailyCap` claimable per UTC day
  (`0` = no cap). A compromised worker key cannot drain a stream in one day.
- **Cancel freezes vesting** — after cancel, `vestedAmount` is pinned to
  the snapshot taken at cancel time; no more pay accrues.
- Pull payments + reentrancy guard + checks-effects-interactions.
- Claim fee in basis points, paid from the claimed amount (same pattern
  as TapeEscrow). `feeBps` is **0 during the demo phase**; the owner can
  raise it up to 5% (`MAX_FEE_BPS`). Cancels/refunds are always fee-free.

## Reuse and credit

StreamPay is a **new product** (not a resubmission of TapeEscrow). It
reuses generic patterns from the sibling repo
`~/workspace/makefun/tapeescrow/` — the minimal `IERC20` interface,
reentrancy guard, custom-error style, fee-cap pattern, and Foundry test
structure — and the `MockUSDC` shape for the local test token
(`MockTUSD8`, 6 decimals). No TapeEscrow code is copied wholesale; the
vesting/milestone/cap logic is written fresh for this challenge. The
QDay rules explicitly allow boilerplate, scaffolding, standard libraries
and templates; third-party code is credited in `NOTICE` (see below).

## Files

| File | What it is |
| --- | --- |
| `contracts/src/StreamPay.sol` | The stream: create → approve milestone → claim → cancel. |
| `contracts/src/MockTUSD8.sol` | Local stand-in for tUSD8 (6 decimals, open mint). Demo only. |
| `contracts/test/StreamPay.t.sol` | 15 Foundry tests (incl. 2000-run fuzz). |
| `contracts/foundry.toml` | Foundry config (solc 0.8.24, optimizer, fuzz runs 2000). |
| `frontend/` | Minimal static demo page (read-only, no wallet). |
| `docs/scoping.md` | Verified challenge rules, chain, faucet, registration. |
| `docs/hackathon.md` | Submission draft (do not submit from this repo). |

## Build + test (local, no tQDAY, no deploy)

Requires [Foundry](https://getfoundry.sh/) (`forge`). `lib/forge-std`
is vendored (git clone stalls on this VM — do not delete).

```
cd contracts
forge build
forge test            # 15 tests, all pass (see below)
```

### Test results (28 Nov 2026, Foundry 1.10.1, solc 0.8.24)

| Suite | Tests | Result |
| --- | --- | --- |
| `StreamPayTest` | 15 | PASS — create + field/funding checks, create rejections (zero worker/token/total/duration, milestone sum > total, >32 milestones, worker == employer), linear vesting (pre-cliff 0, halfway, full, capped), partial claims, claim reverts (non-worker, zero, over-claim, nothing vested), milestone early release before the cliff, milestone reverts (non-employer, bad index, double-approve), cancel (refund = total − vested, vesting frozen, worker claims remainder, double-cancel + post-cancel approve revert), daily cap (exact cap, over-cap revert, next-day reset), no-cap full claim, fee 1% split (99/1), fee cap 5% + owner-only, **2000-run fuzz** (vested ≤ total, claimable consistent, full claim always succeeds), full lifecycle (create → claim → approve → cancel → claim remainder, contract ends at 0) |

One real bug was caught by the tests and fixed before the first green
run: `cancel()` originally refunded `total − vested − claimed`, which
under-refunds the employer by exactly the amount already claimed and
strands it in the contract. The correct refund is `total − vested`
(`vested` already includes paid-out amounts). The fix is documented in
the code comment at the refund line, and `testFullLifecycle` pins the
correct numbers (refund 610M on a 1200M stream with 590M vested and
290M claimed).

Gas (median, local): `createStream` ~293k, `claim` ~132k,
`approveMilestone` ~55k, `cancel` ~88k. Deployment: 1,185,770 gas,
5,467 bytes runtime. One accepted lint warning: `block.timestamp` use
— vesting is inherently time-based, so the warning is by design.

## Deploy to Aevum Testnet (NOT done — needs faucet)

Blocked on: **tQDAY for gas + tUSD8 for testing**, from
https://faucet.qday.info. See `docs/scoping.md` for the full faucet
picture — the important gate: **the recipient address must hold a small
amount on Ethereum mainnet (~0.0001 ETH, or 1 USDT, or 1 USDC)** or the
faucet refuses the claim. The faucet also requires **connecting a wallet**
(the claim is signed on-chain). Nothing in this repo deploys by itself.

When tQDAY is available:

1. Fund the deployer with tQDAY (faucet: 5 tQDAY per claim, once per
   24h per address). Claim tUSD8 from the same faucet for testing.
2. Deploy on Aevum Testnet (chain **44005**, RPC
   https://rpc-test.qday.info):
   - `StreamPay(feeRecipient, 0)` — fee 0 for the demo. No constructor
     token (the token is per-stream, so the real tUSD8 at
     `0x456569838f1d43009A91ebA4263147Afd7233483` is passed to
     `createStream`).
   - `MockTUSD8` is **not** deployed to testnet (local tests only).
3. Verify the contract on the testnet explorer
   (https://explorer-test.qday.info).
4. Record the address in `docs/hackathon.md` and `frontend/config.js`.
5. Smoke-test on testnet: create → warp time (real time) → claim →
   approve milestone → claim → cancel → refund, with real transactions
   and explorer links.

## Known limits

- Milestones are capped at 32 per stream (bounds the approval-sum loop).
- Vesting is second-granularity via `block.timestamp`; sub-second
  precision is not meaningful on-chain.
- The daily cap window is UTC days (`block.timestamp / 86400`), not
  rolling 24h.
- `MockTUSD8.mint` is open to anyone — demo only, never use for real funds.
- The frontend is a read-only demo until the contract is deployed and
  `frontend/config.js` is filled in.

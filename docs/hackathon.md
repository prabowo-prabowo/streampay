# Aevum Builder Challenge #1 — submission draft (DO NOT SUBMIT from this repo)

Parent submits via the DoraHacks page before **11 Dec 2026 08:00 UTC
(15:00 WIB)**. This file is the prepared text; fill in the bracketed
items at submission time.

## Project

- **Name:** StreamPay
- **Track:** Payroll and Vesting
- **Repo:** https://github.com/prabowo-prabowo/streampay (public, MIT, pushed 9 Dec 2026)
- **Access link:** [TODO — static frontend URL; frontend is read-only until the contract is deployed and `frontend/config.js` is filled in]
- **Demo video:** [TODO — ≤3 min; script drafted in `demo/script.md`, blocked on deploy]
- **Contract:** StreamPay on Aevum Testnet (chain 44005) [address TODO
  after deploy]; tUSD8 `0x456569838f1d43009A91ebA4263147Afd7233483`

## Description (for the form)

StreamPay turns a gig's pay into a stream. An employer funds once in
tUSD8; the worker's pay vests linearly after a cliff, and the employer
can release milestone chunks early by approving them. The worker claims
vested pay at any time. The employer can cancel: unvested funds return,
vested pay stays claimable. A per-stream daily spend cap bounds how much
can be claimed in one day — the on-chain half of QDay's agent-wallet
story (session-scoped wallets with spending limits), enforced natively
so a compromised worker key cannot drain a stream in a day.

**Target users:** gig workers and DAO contributors paid in stablecoins
— the LaborX/CryptoTask market, where small jobs are paid late or in a
single lump sum at the end, plus any team paying contributors on a
schedule (bounty programs, hackathon prizes, grant milestones). Reached
via gig listings, freelancer groups, and bounty boards.

**Revenue model:** claim fee in basis points on payouts (0% in the demo;
capped at 5%), plus a later hosted payroll product for teams.

**Why users pay and keep using it:** the worker sees pay accrue daily
instead of waiting for one lump sum; the employer keeps control (cancel
+ milestone approval) without holding funds in a custodial account; and
the rules are verifiable on-chain — anyone can re-run the vesting math
against the contract state.

## Ecosystem features used

- **Aevum Testnet smart contract** — StreamPay on chain 44005, settled
  in the deployed test stablecoin tUSD8.
- **QDay agent primitives (native enforcement)** — spending limits
  (daily claim cap) and session expiry (cancel freezes vesting), the
  on-chain counterparts of QDay's live agent wallets / session keys.
- **Foundry + viem/ethers** — standard EVM tooling, no QDay-specific
  SDK needed on testnet.

## Judging criteria — self-check

- User experience (15): one-page demo — create stream → approve
  milestone → claim → cancel, with live vested/claimable figures.
- Demo (10): end-to-end walkthrough on testnet with transaction hashes
  and explorer links.
- Documentation (10): README with architecture, setup, testnet
  addresses, reproduction steps; this file.
- Innovation (20): milestone-gated streaming — time-based vesting whose
  rate is milestone-gated — plus the native spend-cap / session-expiry
  safety primitives.
- Technical quality (15): 15 Foundry tests incl. 2000-run fuzz; a real
  cancel-refund bug caught by tests and fixed; clean, idiomatic Solidity.
- Real-world utility (15): gig/DAO payroll is a real, recurring payment
  flow with a fee model and a path to mainnet.
- Safety, trust and controls (15): daily spend cap, cancel-freeze,
  pull payments, reentrancy guard, fee cap, least-privilege (only the
  employer approves/cancels, only the worker claims).
- Ecosystem contribution: MIT-licensed, modular, reusable as a payroll
  primitive for other Aevum builders.

## What is still TODO before submit

1. **Register on DoraHacks** (parent, live browser — login method not
   stated on the pages).
2. **tQDAY + tUSD8 from the faucet** — the recipient must hold
   ~0.0001 ETH / 1 USDT / 1 USDC on Ethereum mainnet (see
   docs/scoping.md); the survival wallet holds 0 there.
3. **Deploy StreamPay to Aevum Testnet** + verify on the explorer +
   smoke-test with real transactions.
4. **Public GitHub repo** (MIT) + frontend access link + demo video.
5. **Demo Day (15 Dec, 06:00 UTC = 13:00 WIB)** — if top 5, a human
   must present live; pre-recorded video does not count.

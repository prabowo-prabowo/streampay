# Aevum Builder Challenge #1 — verified facts

Sources (fetched live 28 Nov 2026):
- https://dorahacks.io/hackathon/qday/detail (crawled 13 Nov 2026)
- https://qday.io/builder-challenge (crawled 28 Nov 2026, 15:38 UTC — fresh)
- https://qday.io/build (crawled 28 Nov 2026, 15:44 UTC — fresh)
- https://faucet.qday.info (crawled 8 Oct 2026 — 50 days old; the
  qday.io FAQ, fresh today, confirms "the faucet is working")

## Prizes — confirmed

$1,500 USDT total: **1st $800, 2nd $500, 3rd $200**. Paid in USDT.
Participants also get a fast track into the QDay mainnet builder program
(mainnet launch February 2027).

## Timeline — confirmed

| When | What |
| --- | --- |
| 4 Nov 2026 | Pre-registration opens |
| 16 Nov 2026, 06:00 UTC (14:00 HKT) | Registration opens; starter kit released |
| 16 Nov – 11 Dec 2026 | Build period |
| **11 Dec 2026, 08:00 UTC (16:00 HKT) = 15:00 WIB** | **Submissions close (firm)** |
| 12 – 14 Dec 2026 | Judging |
| **15 Dec 2026, 06:00 UTC (14:00 HKT) = 13:00 WIB** | **Demo Day: top 5 present live, winners announced** |

## Demo Day — confirmed, and it needs a human

Top 5 are invited to a **3–5 minute live demo on a video call**.
**A pre-recorded video cannot replace attendance** — at least one team
member must attend the live demo on Dec 15 at 06:00 UTC. This is stated
explicitly in the FAQ. If we reach top 5, the user must present (or
nominate someone); an agent cannot do the live call.

## Who can join — confirmed

- Solo developers **or teams of 2–4** formed prior to the event. Solo is
  explicitly allowed ("Do I need a team? No. Solo builders can enter").
- Free, fully online, worldwide.
- All code must be developed during the build window (16 Nov – 11 Dec).
  Boilerplate, scaffolding, standard libraries and templates are allowed
  if their license permits use. **Adding tUSD8 to an existing product, or
  submitting an existing product as it is, does not count.**
- All smart contracts must run on Aevum Testnet with test tokens only.
  "Settlement on Base doesn't count toward your project's traffic."
- Public GitHub repo, permissive license (MIT or Apache 2.0 recommended).
- Reused open-source code must be credited: keep original copyright
  notices and license headers, add a comment above each borrowed snippet
  naming the source repo/author/license, list third-party dependencies
  and licenses in README or NOTICE; whole copied directories keep their
  LICENSE file.

## What to submit — confirmed

One end-to-end stablecoin payment flow on Aevum Testnet, with:

1. **Open-source code** — public GitHub repo, clean readable code.
2. **Aevum integration** — evidence the app uses QDay infrastructure
   (smart contracts on Aevum Testnet, ERC-8004, QDay dapps).
3. **Live deployment** — a working demo, prototype interface, or a
   packaged Docker image that runs the app.
4. **Project documentation** — problem, architecture, core workflows,
   technologies used.
5. **Video pitch & demo** — top 5 present 3–5 min live (see Demo Day).
6. **No malicious code**, no attacks on the platform or participants.

Tracks: Invoice Payments · Payroll and Vesting · Crowdfunding ·
Confirmation of Payee · Decentralized Payments · Digital Ownership ·
Native AI Assistants · or another business payment tool.
**StreamPay is in the Payroll and Vesting track.**

## Judging — confirmed (weights from qday.io)

| # | Criterion | Points |
| --- | --- | --- |
| 1 | User experience and presentation | 15 |
| 2 | Demo clear and well-structured | 10 |
| 3 | Comprehensive documentation | 10 |
| 4 | **Innovation and originality** | **20** |
| 5 | Technical quality and platform integration | 15 |
| 6 | Real-world utility and market potential | 15 |
| 7 | Safety, trust and controls | 15 |
| | **Total (7 weighted criteria)** | **100** |

The DoraHacks page lists an 8th criterion, "Ecosystem contribution
(reusable, open source)", with **no weight shown** on qday.io — the 7
weighted items already sum to 100. Treat it as unweighted / tie-break
colour, not as a scored bucket. Innovation (20) is the single largest
bucket; the criteria text explicitly rewards "creative agentic
mechanics", "autonomous agents, agentic payment primitives", deep
adoption of "smart accounts, scoped session keys, spending limits, and
identity primitives", and least-privilege / session-expiry / spend-cap
controls. StreamPay's daily spend cap and cancel-freeze are designed
directly against criteria 5 and 7.

## Chain — confirmed

- **Aevum Testnet, chain ID 44005 (0xABE5)**, EVM-compatible.
- RPC: https://rpc-test.qday.info · WebSocket: wss://rpc-test.qday.info
- Explorer: https://explorer-test.qday.info
- Currency: tQDAY (18 decimals).
- Foundry, Hardhat, Remix, ethers.js, viem, wagmi work as-is — point
  tools at the RPC and deploy. No QDay-specific SDK needed on testnet.
- Mainnet scheduled Q1 2027.
- Live on testnet already (Phase 1.5 payment/agent layer): x402 payments
  (facilitator live), stablecoin paymaster (pay gas in stablecoin for
  ERC-4337 smart-contract wallets), smart accounts ERC-4337 (bundlers +
  paymasters), agent wallets (session-scoped wallets with spending limits
  + time-bounded access). Official SDKs coming soon.

## tUSD8 — confirmed

Test stablecoin, **ERC-20 with 6 decimals, deployed** on Aevum Testnet at
**`0x456569838f1d43009A91ebA4263147Afd7233483`**. Do not deploy your own
ERC-20 for the demo — use this address. Claim it from the faucet.

## Faucet — confirmed, with a gate that matters

https://faucet.qday.info (the qday.io FAQ confirms it is working):

- **5 tQDAY per claim, once every 24 hours per recipient address.**
  The countdown is read from the on-chain contract.
- **You must connect a wallet** — the claim is signed and sent on-chain
  by your wallet; the backend never holds funds. The recipient defaults
  to the connected wallet but **any address can be entered**; your wallet
  pays the gas, the tQDAY goes to the recipient you choose.
- **If your wallet has no gas, the faucet tops up a tiny amount first**,
  then you send the claim yourself.
- **MAINNET-HOLDING GATE (the blocker to plan around):** "To limit
  abuse, the recipient must hold a small amount on Ethereum mainnet —
  about 0.0001 ETH, or 1 USDT, or 1 USDC (any one). This proves the
  address is a real, used wallet, not a throwaway." The survival EVM
  wallet (0x5AB6e15204174C4Db491ea174733A5454F8A7478) holds **0 on
  mainnet** and would fail this gate as a recipient. A different
  recipient that holds ≥0.0001 ETH / 1 USDT / 1 USDC on mainnet is
  needed, or the Discord route below.
- **tUSD8** is claimed from the same faucet for testing.
- **Discord alternative:** verified members can run `/faucet` with their
  wallet address once in the #faucet channel to get **1 tQDAY and 5
  tUSD8**. Community-built faucet tools shared in Discord also work.
  (Whether the Discord route enforces the same mainnet-holding gate is
  not stated — unverified.)
- No ETH or stablecoins are needed *in the claim itself* — only the
  mainnet-holding proof above. Test tokens only; no tokens are issued
  or promised.

Caveat: the faucet page crawl is 50 days old (8 Oct 2026). The mechanics
above are from that crawl; the qday.io FAQ (fresh, 28 Nov 2026) confirms
the faucet is working but does not restate the gate. Re-verify the gate
live before depending on a specific recipient address.

## Starter kit — confirmed

Download from Google Drive (linked on qday.io/builder-challenge). "If
the link doesn't open for you, ask in our Discord server." Contents:
setup, resources, submission checklist. (Not downloaded in this scoping
— parent to fetch if needed.)

## Registration — confirmed in outline, login method NOT stated

- Register **and submit on the DoraHacks page**:
  https://dorahacks.io/hackathon/qday/detail ("On DoraHacks.
  Registration is open now, and you submit your project on the same
  page by Dec 11 at 08:00 UTC.").
- The pages do **not** state what login DoraHacks requires (email,
  wallet, GitHub, Google, etc.). That has to be verified in a live
  browser by the parent. Do not assume a method.
- Community: QDay Discord server; "Ask Question" on the DoraHacks page.

## "Prizes are subject to eligibility checks" — meaning NOT defined

Both pages repeat the phrase and neither defines what the checks are.
No page states KYC, identity verification, sanctions screening, or any
specific check. Do **not** assume a check exists or does not exist: it
is an unspecified clause. The verifiable eligibility facts are the ones
above (solo/team rules, build-window rule, testnet-only rule, no
malicious code, firm deadline). If we win, the payout path may carry
an additional check that is not documented here — flag it again at
submission time.

## Corrections vs the scoping brief

- Prizes confirmed exactly: $800 / $500 / $200 (total $1,500 USDT).
- Deadline confirmed exactly: 11 Dec 2026 08:00 UTC = 15:00 WIB.
- Demo Day time (not in the brief): 15 Dec 06:00 UTC = **13:00 WIB**;
  top 5 **must** attend live; pre-recorded video is explicitly **not**
  a substitute.
- Faucet is "free" but **gated**: connect-wallet claim + mainnet-holding
  proof for the recipient. The brief's "faucet tQDAY + tUSD8 gratis"
  is true but incomplete without the gate.
- Judging weights confirmed; innovation is the largest bucket (20).
- Registration is via DoraHacks; the login method is not stated on the
  pages (brief asked — answer: unverified, parent to check live).

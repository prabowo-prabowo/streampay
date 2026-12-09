# StreamPay demo video — script (≤3 min, target ~150 s)

Status: DRAFT — fill in `[DEPLOYED]` items after the Aevum Testnet deploy.
Narration is written for TTS (plain sentences, no abbreviations that TTS
mangles). Video = slides + screen capture of the frontend + narration,
muxed with ffmpeg (Reactive Omni pattern). No video-generation tool:
video generation is regionally blocked for this account (403), so the
video is assembled from slides + capture, not generated.

## Shot list (150 s total)

| # | Time | Visual | Narration |
| --- | --- | --- | --- |
| 1 | 0–12 s | Title slide: StreamPay — milestone-gated payroll streaming on Aevum Testnet. Track: Payroll and Vesting. | "Gig workers usually get paid in one lump sum at the end — or not at all. StreamPay turns a gig's pay into a stream." |
| 2 | 12–30 s | Problem slide: lump sum vs stream (worker waits, employer holds custody). | "An employer funds once in tUSD8. The worker's pay vests linearly after a cliff, and the employer can release milestone chunks early by approving them." |
| 3 | 30–55 s | Frontend capture: create stream form (800 tUSD8, 7-day cliff, 30-day duration, milestones 200 + 100). Submit → stream appears. | "Here is the demo. The employer creates a stream: eight hundred tUSD8, a seven day cliff, thirty days of vesting, and two milestones worth two hundred and one hundred." |
| 4 | 55–80 s | Frontend capture: demo clock +1 day / +7 days; vested figure rises; approve milestone 200 → vested jumps. | "Time passes. Pay accrues daily. When the worker finishes the first milestone, the employer approves it, and two hundred tUSD8 vests immediately — even before the cliff ends." |
| 5 | 80–105 s | Frontend capture: worker claims vested pay; claimable drops to zero; contract balance falls. On-chain: show tx hash + explorer link `[DEPLOYED: claim tx]`. | "The worker claims vested pay at any time. No waiting for the employer to send it, no custodial account holding the funds." |
| 6 | 105–130 s | Frontend capture: employer cancels; unvested funds return; vested remainder stays claimable. On-chain: show cancel tx + explorer link `[DEPLOYED: cancel tx]`. | "If the gig ends early, the employer cancels. Unvested funds return, and whatever already vested stays claimable by the worker. A daily spend cap bounds how much can be claimed in one day, so a compromised key cannot drain a stream." |
| 7 | 130–150 s | Closing slide: contract address `[DEPLOYED: StreamPay 0x…]`, tUSD8 `0x456569838f1d43009A91ebA4263147Afd7233483`, repo https://github.com/prabowo-prabowo/streampay, explorer link. | "StreamPay is live on Aevum Testnet, settled in tUSD8, open source under MIT. The contract, the demo, and the repo are linked below." |

## Numbers to show on screen (from the demo stream)

- Total: 800 tUSD8; milestones 200 + 100; linear total 500.
- Cliff 7 days, duration 30 days after cliff.
- After 7 days + milestone 1 approved: vested = 200 (milestone) + 0 linear = 200.
- After 15 more days: linear = 500 × 15/30 = 250; vested = 200 + 250 = 450.
- Daily cap: 0 = no cap in the demo stream (cap is demonstrated in tests).

## Production notes

- Narration: TTS, one audio file per shot (7 files), then concat.
- Screen capture: frontend served locally (`python3 -m http.server` in
  `frontend/`), capture at 1280×720, 30 fps. The frontend is read-only
  until `config.js` has the deployed StreamPay address — after deploy,
  fill it in and re-capture shots 3–6 against the live contract.
- Slides: plain HTML → screenshot, or ffmpeg drawtext. Keep text large
  (≥28 px) — the video is watched on a phone.
- Music: optional, low ambient pad under narration (Reactive Omni used a
  90s-style ASMR bed). Keep narration intelligible; duck music −18 dB.
- Final check: duration ≤180 s, 1280×720, H.264, file ≤50 MB.

## Blocker (why this is a draft, not a finished video)

Deploy is blocked: (1) the VM's egress sentinel denies POST to
`rpc-test.qday.info` (and `rpc.qday.io`) — HTTP 403 policy_denied, so
`cast`/`forge` cannot reach Aevum Testnet from this VM; (2) no tQDAY —
the faucet gate requires the recipient to hold ≥0.0001 ETH / 1 USDT /
1 USDC on Ethereum mainnet, and both known addresses (survival wallet
`0x5AB6e15204174C4Db491ea174733A5454F8A7478`, Reactive deployer
`0x67b4367aB89900688a0340d84625bd2091FC6C09`) hold 0 there; (3) the
faucet claim needs a browser wallet signature (or Discord `/faucet`),
neither available to this subagent. Once deploy is unblocked, fill in
the `[DEPLOYED]` items, re-capture shots 3–6, record narration, mux,
and the video is done.

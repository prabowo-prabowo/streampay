// StreamPay demo app — read-only demo, no wallet, no transactions.
// All state is local (localStorage); the math lives in vesting.js.
(function () {
  "use strict";

  const DAY = 86400;
  const UNIT = 1_000_000; // 1 tUSD8 = 1,000,000 units
  const STORE_KEY = "streampay-demo-v1";
  // Fixed demo clock start so the seeded streams show interesting states.
  const DEMO_START = 1_700_000_000 + 10 * DAY;

  const $ = (id) => document.getElementById(id);
  const fmt = (units) => (units / UNIT).toLocaleString("en-US", { maximumFractionDigits: 2 });
  const fmtDate = (ts) => new Date(ts * 1000).toISOString().slice(0, 10);
  const shortAddr = (a) => a.slice(0, 6) + "…" + a.slice(-4);

  function seedStreams() {
    const t0 = 1_700_000_000; // streams created 10 days before DEMO_START
    return [
      {
        id: 0, title: "Landing page — 1200 tUSD8",
        employer: "0xE001000000000000000000000000000000000000",
        worker: "0xB002000000000000000000000000000000000000",
        total: 1200 * UNIT, linearTotal: 900 * UNIT,
        start: t0, cliffSeconds: 7 * DAY, durationSeconds: 30 * DAY,
        dailyCap: 0, claimed: 0,
        milestones: [
          { amount: 200 * UNIT, approved: false },
          { amount: 100 * UNIT, approved: false },
        ],
        cancelled: false, vestedAtCancel: 0,
      },
      {
        id: 1, title: "Docs translation — 500 tUSD8",
        employer: "0xE001000000000000000000000000000000000000",
        worker: "0xB002000000000000000000000000000000000000",
        total: 500 * UNIT, linearTotal: 500 * UNIT,
        start: t0 + 5 * DAY, cliffSeconds: 0, durationSeconds: 14 * DAY,
        dailyCap: 100 * UNIT, claimed: 150 * UNIT,
        milestones: [],
        cancelled: false, vestedAtCancel: 0,
      },
      {
        id: 2, title: "Audit review — 2000 tUSD8 (cancelled)",
        employer: "0xE001000000000000000000000000000000000000",
        worker: "0xB002000000000000000000000000000000000000",
        total: 2000 * UNIT, linearTotal: 1800 * UNIT,
        start: t0, cliffSeconds: 7 * DAY, durationSeconds: 30 * DAY,
        dailyCap: 0, claimed: 290 * UNIT,
        milestones: [
          { amount: 200 * UNIT, approved: true },
          { amount: 100 * UNIT, approved: false },
        ],
        cancelled: true, vestedAtCancel: 590 * UNIT,
      },
    ];
  }

  function loadState() {
    try {
      const raw = localStorage.getItem(STORE_KEY);
      if (raw) return JSON.parse(raw);
    } catch (e) { /* fall through to seed */ }
    return { now: DEMO_START, streams: seedStreams(), nextId: 3 };
  }

  function saveState() {
    localStorage.setItem(STORE_KEY, JSON.stringify(state));
  }

  let state = loadState();

  function streamById(id) {
    return state.streams.find((s) => s.id === id);
  }

  function render() {
    $("demo-now").textContent = fmtDate(state.now) + " (demo clock)";
    const wrap = $("streams");
    wrap.innerHTML = "";
    for (const s of state.streams) {
      const vested = vestedAmount(s, state.now);
      const claim = claimable(s, state.now);
      const pct = Math.min(100, Math.round((vested / s.total) * 100));
      const card = document.createElement("div");
      card.className = "card";
      card.innerHTML =
        "<h3>" + escapeHtml(s.title) + "</h3>" +
        "<p>Worker " + shortAddr(s.worker) + " · total <b>" + fmt(s.total) + " tUSD8</b>" +
        " · cliff " + (s.cliffSeconds / DAY) + "d · duration " + (s.durationSeconds / DAY) + "d" +
        (s.dailyCap > 0 ? " · cap " + fmt(s.dailyCap) + "/day" : "") + "</p>" +
        '<div class="bar"><div class="fill" style="width:' + pct + '%"></div></div>' +
        "<p>Vested <b>" + fmt(vested) + "</b> · claimed " + fmt(s.claimed) +
        " · claimable <b>" + fmt(claim) + "</b>" +
        (s.cancelled ? ' · <span class="badge cancelled">CANCELLED — vested frozen at ' + fmt(s.vestedAtCancel) + "</span>" : "") + "</p>" +
        "<div class='milestones'>" + s.milestones.map((m, i) =>
          "<span class='ms " + (m.approved ? "on" : "") + "'>M" + (i + 1) + ": " + fmt(m.amount) +
          (m.approved ? " ✓ approved" :
            " <button data-act='approve' data-id='" + s.id + "' data-i='" + i + "'" +
            (s.cancelled ? " disabled" : "") + ">Approve</button>") +
          "</span>"
        ).join(" ") + "</div>" +
        "<div class='actions'>" +
        "<input type='number' min='0' step='1' value='" + (claim / UNIT) + "' data-claim-input='" + s.id + "' /> tUSD8 " +
        "<button data-act='claim' data-id='" + s.id + "'" + (claim <= 0 ? " disabled" : "") + ">Claim</button> " +
        "<button data-act='cancel' data-id='" + s.id + "'" + (s.cancelled ? " disabled" : "") + ">Cancel stream</button>" +
        "</div>";
      wrap.appendChild(card);
    }
    renderContracts();
  }

  function renderContracts() {
    const el = $("contracts");
    const sp = CONFIG.contracts.streamPay;
    el.innerHTML =
      "<p>tUSD8 (deployed test stablecoin): <a href='" + CONFIG.explorer + "/address/" + CONFIG.contracts.tusd8 +
      "' target='_blank' rel='noopener'>" + CONFIG.contracts.tusd8 + "</a></p>" +
      "<p>StreamPay: " + (sp
        ? "<a href='" + CONFIG.explorer + "/address/" + sp + "' target='_blank' rel='noopener'>" + sp + "</a>"
        : "<span class='badge todo'>TODO — deploy to Aevum Testnet first</span>") + "</p>" +
      "<p>Chain: Aevum Testnet (44005) · RPC " + CONFIG.chain.rpc +
      " · faucet <a href='" + CONFIG.faucet + "' target='_blank' rel='noopener'>faucet.qday.info</a></p>";
  }

  function escapeHtml(s) {
    return String(s).replace(/[&<>"']/g, (c) => ({
      "&": "&amp;", "<": "&lt;", ">": "&gt;", '"': "&quot;", "'": "&#39;",
    }[c]));
  }

  // ---- events (delegated) ----
  document.addEventListener("click", (ev) => {
    const btn = ev.target.closest("button[data-act]");
    if (!btn) return;
    const id = Number(btn.getAttribute("data-id"));
    const s = streamById(id);
    if (!s) return;
    const act = btn.getAttribute("data-act");
    if (act === "approve") {
      const i = Number(btn.getAttribute("data-i"));
      s.milestones[i].approved = true;
    } else if (act === "claim") {
      const input = document.querySelector("[data-claim-input='" + id + "']");
      const amount = Math.floor(Number(input.value) * UNIT);
      const avail = claimable(s, state.now);
      if (amount > 0 && amount <= avail) {
        s.claimed += amount;
      }
    } else if (act === "cancel") {
      if (!s.cancelled) {
        s.vestedAtCancel = vestedAmount(s, state.now);
        s.cancelled = true;
      }
    }
    saveState();
    render();
  });

  $("clock-plus-1").addEventListener("click", () => { state.now += DAY; saveState(); render(); });
  $("clock-plus-7").addEventListener("click", () => { state.now += 7 * DAY; saveState(); render(); });
  $("clock-reset").addEventListener("click", () => {
    localStorage.removeItem(STORE_KEY);
    state = loadState();
    render();
  });

  $("create-form").addEventListener("submit", (ev) => {
    ev.preventDefault();
    const f = ev.target;
    const total = Math.floor(Number(f.total.value) * UNIT);
    const milestoneAmounts = f.milestones.value.split(",")
      .map((x) => x.trim()).filter(Boolean).map((x) => Math.floor(Number(x) * UNIT));
    const milestoneSum = milestoneAmounts.reduce((a, b) => a + b, 0);
    if (!(total > 0) || milestoneSum > total) return;
    const s = {
      id: state.nextId++,
      title: f.title.value || ("Stream #" + state.nextId),
      employer: "0xE001000000000000000000000000000000000000",
      worker: f.worker.value || "0xB002000000000000000000000000000000000000",
      total, linearTotal: total - milestoneSum,
      start: state.now,
      cliffSeconds: Math.floor(Number(f.cliff.value) * DAY),
      durationSeconds: Math.floor(Number(f.duration.value) * DAY),
      dailyCap: Math.floor(Number(f.cap.value) * UNIT),
      claimed: 0,
      milestones: milestoneAmounts.map((a) => ({ amount: a, approved: false })),
      cancelled: false, vestedAtCancel: 0,
    };
    state.streams.push(s);
    saveState();
    render();
    f.reset();
  });

  render();
})();

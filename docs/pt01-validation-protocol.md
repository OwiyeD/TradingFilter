# PT-01: Paper Trading Validation Protocol

**Status:** Active  
**Start date:** 2026-06-25  
**End date:** 2026-09-25 (90 days)  
**Platform:** Alpaca Markets (paper account)  
**Account size:** $100,000 paper capital  
**Risk per trade:** 1% of account ($1,000)  

---

## Purpose

PT-01 answers a specific question: **does this system behave in live conditions the way the backtest predicted?**

It is not an optimisation exercise. Parameters are frozen for the duration. The system runs exactly as designed on June 25, and is measured against acceptance criteria written before any live data was seen.

The 90-day window is the minimum required to:
- See at least 20 completed trades (needed for statistical validity in H1)
- Cover at least one full market regime transition
- Run ≥ 60 scheduled pipeline executions (needed for H3 uptime measurement)

---

## Three Hypotheses

### H1 — Trading Performance

**Claim:** The system's forward expectancy is consistent with its backtest benchmark.

| Metric | Backtest benchmark | PT-01 threshold |
|---|---|---|
| Forward expectancy (R-multiple avg) | 0.232R | Within ±0.30R of 0.232R |
| Win rate | 50% | ≥ 40% (lower bound) |

**Evidence required:** ≥ 20 completed trades with recorded R-multiples. The R-multiple is size-neutral — a 5-share and a 50-share trade of the same setup score identically.

**What "within tolerance" means:** The backtest produced 0.232R. If the live system produces −0.068R or +0.532R, it passes. This is a wide tolerance, appropriate for a 90-day window where sampling variance is high. Narrower gates are reserved for Phase 2 (6-month assisted live trading).

### H2 — Execution Integrity

**Claim:** The order management system correctly routes, submits, and tracks bracket orders through Alpaca.

| Metric | Threshold |
|---|---|
| Orders reaching broker | ≥ 1 confirmed submission |
| Fill confirmation | ≥ 1 FILLED status in orders table |
| Unintended rejections | 0 after initial debugging |
| Bracket leg integrity | Stop and take-profit legs confirmed live at Alpaca |

**What this tests:** Not strategy profitability — purely plumbing. Can the system place a bracket order and have it execute correctly? This is a prerequisite for H1 even being meaningful.

### H3 — Operational Reliability

**Claim:** The scheduled pipeline runs reliably enough to be trusted as the primary trade signal source.

| Metric | Threshold |
|---|---|
| Scheduled run uptime | ≥ 90% of expected trading days |
| Error rate | Zero unhandled exceptions in `errors_json` |
| Audit chain integrity | No broken `prev_run_hash` links |

**Why 90%:** A system that misses 1-in-10 scheduled runs has a meaningful probability of missing a critical exit signal. 90% is the minimum for operational trust. 95%+ is the target.

---

## What Is Frozen During PT-01

The following cannot change without triggering a formal §18 amendment:

- Signal engine logic
- Model parameters (`atr_stop_multiplier`, `rsi_range`, `relVol_threshold`, etc.)
- Regime gate configuration
- Circuit breaker thresholds
- Watchlist composition
- Portfolio risk settings (`risk_pct`, `max_heat`, `account_size`)
- Acceptance criteria thresholds

**What can change without an amendment:**
- Bug fixes that do not affect signal output (UI fixes, logging improvements)
- Infrastructure changes (scheduler timing, DB migrations that add columns)
- Documentation

---

## Governance During PT-01

### Branch separation

- **Branch A (DEV/PROD):** Production-frozen. Only bug fixes. This is the system under measurement.
- **Branch B (research):** Free to evolve. New engines, new models, new architecture. Nothing reaches production until PT-01 completes.

### Incident log

Every anomaly — missed runs, unexpected rejections, data gaps, circuit breaker trips — is recorded in [`INCIDENT_LOG.md`](../INCIDENT_LOG.md) with root cause and PT-01 impact assessment. Document first, patch second.

### Decision log

Every governance decision — including decisions not to act — is recorded in [`DECISION_LOG.md`](../DECISION_LOG.md) with rationale and alternatives considered.

---

## Live Status Tracking

The PT-01 dashboard tab tracks hypotheses in real time:

```
H1 · TRADING PERFORMANCE
  Forward expectancy:   [live] vs 0.232R benchmark
  Closed trades:        [live] (need ≥20 for significance)
  Convergence:          PENDING / PASS / FAIL

H2 · EXECUTION INTEGRITY
  Orders submitted:     [live]
  Orders filled:        [live]
  Convergence:          PASS (once ≥1 fill confirmed)

H3 · OPERATIONAL UPTIME
  Expected run days:    [live]
  Actual run days:      [live]
  Uptime:               [live]%
  Status:               PASS (≥90%) / BELOW TARGET
```

---

## What Happens After PT-01

If all three hypotheses pass:

1. Full acceptance criteria review (all 17 sections, ~40 criteria)
2. §18 sign-off on any criteria that are still PENDING
3. Move from paper to **assisted live execution** (human approves each order before submission)
4. 6-month assisted live trading period before full auto-execution on real capital

If any hypothesis fails:

1. Root cause analysis documented
2. If H1: strategy review (not parameter tuning — model design review)
3. If H2: execution debugging, re-run after fix
4. If H3: infrastructure review; PT-01 clock may be restarted

---

## Why This Protocol Exists

Most retail quant projects skip validation entirely, or validate with a backtest that was designed after seeing the returns. PT-01 is the answer to a specific critique: *"How do you know the backtest wasn't overfitted?"*

The honest answer is: you don't, until you run it forward. PT-01 is the structured way to do that — with pre-committed thresholds, frozen parameters, and an immutable audit trail so that the result is interpretable regardless of which direction it goes.

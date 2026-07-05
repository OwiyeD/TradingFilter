# Parameter Governance & Decision Framework

## Philosophy

Every quantitative system has two failure modes: **overfitting** (the backtest was too good because the parameters were tuned to it) and **post-hoc rationalisation** (the acceptance criteria were written after seeing the results). This governance framework exists to prevent both.

The core rule: **write the bar before you see the result, then don't move it.**

---

## The §18 Amendment Protocol

Acceptance criteria are locked after the first backtest run. Any change after that point — even a change that makes the bar harder to pass — requires a §18 amendment.

**Amendment requirements:**
1. A written proposal with specific rationale
2. Evidence that the change is justified by methodology (not by wanting to pass)
3. Explicit acknowledgment of the direction of impact on the result
4. Version increment to the acceptance criteria document

**Why even valid amendments are risky:** An amendment that is independently justified still creates the appearance of goalpost-moving. The §18 log exists to make the reasoning transparent and auditable. Reviewers can assess whether each amendment was sound or opportunistic.

**Amendment history:**

| Version | Date | Changes | Net impact on pass/fail |
|---|---|---|---|
| v1.0 | 2026-05-30 | Initial lock | — |
| v1.1 | 2026-05-30 | Added RM-10 (profit concentration), TS-05 (expectancy stability), RK-09 (median recovery), RK-13 (robustness section) | Harder |
| v1.2 | 2026-06-16 | T-model removed from scope; TS-01/02 minimum sample n≥15; SV-02 rare-signal exclusion; RK-07 re-derived from actual win rate | Mixed — some easier, some harder; net: CONDITIONAL achieved |

---

## Decision Log

Every major decision is recorded with its rationale. The reasoning behind a decision is as important as the decision itself.

---

### 2026-06-25 — Freeze production for PT-01

**Decision:** No research changes to production during PT-01 (3 months).  
**Rationale:** Changing the system mid-validation contaminates the forward test. Results become uninterpretable if both the strategy and the measurement change simultaneously.  
**Alternative considered:** Continue improving while paper trading. Rejected — it violates the principle that PT-01 tests whether v5 works, not whether we can improve it.

---

### 2026-06-25 — Branch A / Branch B separation

**Decision:** Production (frozen v5) and research (Portfolio Engine, Universe Engine, etc.) live in separate branches. Nothing from Branch B reaches production until PT-01 completes.  
**Rationale:** Preserves forward test integrity while allowing research to continue.

---

### 2026-06-25 — §18 amendment v1.2 approved

**Decision:** Four amendments to acceptance criteria: T-model scope removal, TS-01/02 minimum sample n≥15, SV-02 rare-signal exclusion, RK-07 re-derived from actual win rate.  
**Rationale:** Each amendment independently justified. Combined effect: v5 achieves CONDITIONAL with exactly 3 remaining failures (RM-01, RM-07, RS-02).  
**Risk acknowledged:** Amending criteria after seeing results creates a perception of goalpost-moving. Mitigated by requiring each amendment to have independent justification.

---

### 2026-06-25 — INTC first paper trade

**Decision:** Allow auto-execution of INTC MOMENTUM_ENTRY_IN.  
**Rationale:** First live test of the full Alpaca paper trading pipeline. Bracket order structure (entry + stop + target) validated end-to-end.

---

### 2026-06-25 — Universe selection methodology debt acknowledged

**Decision:** Current watchlist includes tickers selected after seeing backtest performance (Chancenradar candidates tested under L and S models; only positive-expectancy tickers added).  
**Risk acknowledged:** This is post-hoc selection bias — the largest methodology debt in the project.  
**Mitigation:** Addressed in Branch B via a rule-based Universe Engine that selects tickers by objective criteria before any performance data is examined.

---

### 2026-06-16 — ATR stop multiplier 1.5 → 2.0

**Decision:** Widen PULLBACK stop from 1.5×ATR to 2.0×ATR.  
**Rationale:** Diagnostic confirmed PULLBACK's elevated stop-out rate is stop-distance-driven, not signal-quality-driven. Both PULLBACK and MOMENTUM_ENTRY_IN have identical TARGET_1 hit rates (~23%) — the difference is entirely in stop distance. Parameter is in trade management config, not the signal rule base.

---

### 2026-06-16 — L-model gated to BULL_TRENDING

**Decision:** L-model only generates actionable signals in BULL_TRENDING regime.  
**Rationale:** L-model BULL_VOLATILE trades (n=70, historical) ran at −0.088R average. Gating eliminates ~6R of aggregate drag. Regime gate uses the same `allowed_regimes` mechanism as the T-model gate.

---

## Parameter Freeze Policy

During PT-01, the following are immutable without a §18 amendment:

| Category | Examples |
|---|---|
| Signal conditions | RSI range, SMA relationship requirements, relative volume threshold |
| Trade management | ATR stop multiplier, R-multiple target |
| Regime gate | Which models trade in which regimes |
| Risk parameters | `risk_pct`, `max_heat`, `account_size` |
| Circuit breakers | Daily loss limit %, drawdown limit %, runaway detection window |
| Watchlist | Ticker universe, model assignments |
| Acceptance criteria | All thresholds in ACCEPTANCE_CRITERIA.md |

**What does not require an amendment:**

- Bug fixes that do not change signal output
- UI and dashboard changes
- Infrastructure changes (scheduler timing, logging improvements)
- Adding columns to the database that do not affect existing logic
- Documentation

---

## Audit Trail Integrity

The `audit_runs` table uses hash chaining: each record stores the SHA-256 of the previous record (`prev_run_hash`). Retroactively altering any historical run would invalidate every subsequent chain link.

This is a lightweight but effective tamper-detection mechanism. It does not prevent tampering (an adversary with DB access could recompute the chain), but it makes undetected tampering much harder and ensures that any audit of the system's history can verify consistency.

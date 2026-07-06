# FSM 5.0 — Live Capital Acceptance Criteria

**Version:** 1.2  
**Status:** LOCKED — any change after first backtest run requires a signed amendment (see §18)  
**v1.0 locked:** 2026-05-30  
**v1.1 locked:** 2026-05-30 — added profit concentration (RM-10), expectancy stability (TS-05), median recovery (RK-09), robustness section (§13); RK-07 and ML-02 annotated with rationale  
**v1.2 amended:** 2026-06-16 — scope L/S only (T-model removed); TS-01/TS-02 minimum sample n≥15; SV-02 rare-signal exclusion; RK-07 re-derived from actual win rate (see §18 log)  
**Scope:** FSM 5.0 signal engine, L/S models, default portfolio watchlist  
**Authorises:** Transition from paper trading to assisted live execution  
**Does NOT authorise:** Auto-execute — requires a separate gate after 6+ months of assisted trading

> **Note on internal references:** Milestone codes (M0.x through M6.x) refer to the private codebase's phase structure (data integrity → signal engine → regime filter → backtesting → scheduling → execution). They map to the pipeline stages described in [`docs/architecture.md`](docs/architecture.md).

---

## 1. Purpose

This document defines every quantitative threshold FSM 5.0 must satisfy before any real capital is committed. These criteria are pre-committed — written before the backtest is run — to prevent post-hoc rationalisation. The number "passes" means nothing if the bar was set after seeing the results.

**Governing principle:** The question is not "do these signals have any logic?" — they derive from an institutionally reviewed scoring system (ICICPE_2026). The question is: "do these thresholds, on this watchlist, under real market conditions, produce positive expectancy that survives transaction costs, regime changes, parameter perturbation, and walk-forward validation?"

**Two categories of criteria.** Most criteria in this document are framework-level validations — they test whether the backtesting methodology is sound and the equity curve is robust. A small number are strategy-level validations — they test whether specific FSM signal conditions hold for this watchlist. Where a criterion is strategy-level, it is annotated explicitly. A strategy-level criterion failure means the signal design warrants review, not that the threshold should be moved.

---

## 2. Scope Clarification — Tradeable Signals

Not every FSM signal produces a trade entry. Apply this table strictly before computing any statistics.

| Signal | Model | Action | Included in performance stats? | Reason |
|--------|-------|--------|-------------------------------|--------|
| `MOMENTUM_SCALE_IN` | L | GREEN | **YES** | Primary entry |
| `PULLBACK` | L | GREEN | **YES** | Primary entry |
| `MOMENTUM_ENTRY_IN` | L | GREEN | **YES** | Primary entry |
| `BREAKOUT` | S | YELLOW | **YES** | Primary entry |
| `CONTINUATION` | S/L | YELLOW | **Informational only** | Hold signal — not a primary entry; reported separately, not load-bearing for authorization |
| `REVERSAL` | T | YELLOW | **YES** | Primary entry (high-risk; separate threshold in RM-04) |
| `FAILED_MOVE` | T | YELLOW | **EXCLUDED** | Exit/warning signal — no trade parameters computed |
| `EARLY_BREAKOUT` | S | YELLOW | **EXCLUDED** | Pre-alert — catalogue explicitly states "no entry yet" |
| `TIMING_NOT_OK` | any | RED | **EXCLUDED** | Not a signal; absence of conditions |

**Tradeable signal set (used for all criteria below):** MOMENTUM_SCALE_IN, PULLBACK, MOMENTUM_ENTRY_IN, BREAKOUT, REVERSAL, and CONTINUATION (informational).

---

## 3. Pre-Conditions

These are not performance thresholds — they are conditions that make the evaluation structurally valid. A single pre-condition failure voids the entire evaluation.

| ID | Pre-condition | Required state |
|----|--------------|----------------|
| PC-01 | Backtest period length | ≥ 2 full calendar years of data |
| PC-02 | Bear market coverage | ≥ 1 period where SPY closed below its 200-day SMA for ≥ 10 consecutive trading days |
| PC-03 | Data integrity | Zero signals generated from data flagged by the integrity layer (split anomaly, insufficient bars, stale data) |
| PC-04 | No lookahead bias | Verified by unit tests: indicator value at bar T uses only data from bars 0..T |
| PC-05 | Entry discipline | All entries at T+1 open price — not T close |
| PC-06 | Exit discipline | Stop checked against intraday low; target checked against intraday high |
| PC-07 | Walk-forward structure | Minimum 3 in-sample/out-of-sample splits; minimum 6 months out-of-sample per split; splits are sequential — no overlap |
| PC-08 | Calendar guard active | Backtest skips non-NYSE trading days (weekends + holidays); no phantom signals on closed days |

---

## 4. Statistical Validity

These must be satisfied before performance thresholds are evaluated. Failing statistical validity means the data is insufficient for a conclusion — extend the backtest period, do not adjust thresholds.

| ID | Metric | Minimum | Fail action |
|----|--------|---------|-------------|
| SV-01 | Total completed trades (all tradeable signals) | ≥ 100 | Extend backtest period |
| SV-02 | Trades per tradeable signal type | ≥ 30 per signal; signals with **< 10 trades** in the backtest period are excluded from this check and marked not-independently-validated | Signal with < 30 trades is reported but excluded from Kelly sizing and individual signal authorization *(v1.2: signals with <10 trades excluded from pass/fail — structural rarity is not a system failure)* |
| SV-03 | Trades per model class | ≥ 30 per model (L, S) | Model with < 30 trades cannot be independently authorized *(v1.2: scope reduced to L/S — T-model removed per §18 amendment)* |
| SV-04 | Calendar year granularity | Statistics computed separately for each calendar year in the backtest period | A year with negative expectancy fails the authorization even if aggregate is positive |
| SV-05 | Watchlist coverage | ≥ 7 of 10 tickers produce ≥ 5 tradeable signals in the backtest period | Fewer means the watchlist is too sparse to validate the engine |

---

## 5. Return Metrics

| ID | Metric | Threshold | Notes |
|----|--------|-----------|-------|
| RM-01 | Combined expectancy (gross) | > **+0.30R** per trade | Weighted average across all tradeable signals; CONTINUATION excluded from this average |
| RM-02 | Combined expectancy (net) | > **+0.15R** per trade | After applying transaction costs per §10; must hold independently |
| RM-03 | Win rate — overall | ≥ **35%** across all tradeable closed trades | Mathematical floor for 2R:1R is 33.3%; 35% provides a 1.7% margin |
| RM-04 | ~~Win rate — REVERSAL signal specifically~~ | ~~≥ 38%~~ | *Removed in v1.2.* T-model (REVERSAL) removed from scope — proven net-negative in all regimes across full §13 range (regime sweep across all parameter variants). |
| RM-05 | Profit factor (gross) | ≥ **1.5** | Below 1.5: system is marginal — one adverse period eliminates the edge |
| RM-06 | Profit factor (net) | ≥ **1.3** | After transaction costs |
| RM-07 | Average R per winning trade | ≥ **1.5R** | Confirms 2R targets are actually being reached in practice, not merely set |
| RM-08 | GREEN signal expectancy vs. YELLOW signal expectancy | GREEN must be **> YELLOW** | Framework-level integrity check: GREEN signals have stricter entry conditions than YELLOW; if they do not outperform, the signal hierarchy is structurally broken |
| RM-09 | OOS expectancy vs. IS expectancy | OOS ≥ **50%** of IS | Larger degradation signals in-sample overfitting |
| RM-10 | Profit concentration — top 5 trades | Top 5 trades contribute ≤ **35%** of total gross profit | Prevents a small number of outlier wins from carrying the system while the bulk of trades underperform. With ≥ 100 total trades, top 5 = top 5% of positions; contributing ≤ 35% of profit allows for above-average winners without systemic dependency on outliers. |

---

## 6. Risk Metrics

| ID | Metric | Threshold | Notes |
|----|--------|-----------|-------|
| RK-01 | Annualised Sharpe ratio | ≥ **1.0** | Computed on daily equity curve returns; risk-free rate = 0 |
| RK-02 | Annualised Sortino ratio | ≥ **1.3** | Penalises downside deviation only — more relevant than Sharpe for trading systems; threshold is higher than Sharpe because the downside-only denominator is smaller |
| RK-03 | Maximum peak-to-trough equity drawdown | ≤ **20%** of starting equity | Computed on rolling equity curve, not individual trade P&L |
| RK-04 | Calmar ratio | ≥ **0.5** (annualised return / max DD) | Below 0.5: the return earned does not justify the capital drawn down |
| RK-05 | Recovery factor | ≥ **1.5** (net total profit / max DD) | The system must earn at minimum 1.5× what it drawdowns; below this it is not compounding |
| RK-06 | Maximum drawdown duration | ≤ **90 consecutive trading days** (~4 calendar months) | Beyond this, the psychological pressure to override the system becomes unmanageable for a discretionary operator |
| RK-07 | Maximum consecutive losses | ≤ **10 trades** | *Rationale (v1.2):* Originally ≤8, derived from the RM-03 win-rate floor of 35% (`0.65^8 ≈ 3.2%`). Re-derived for actual v5 win rate of 50%: `0.50^10 = 0.10%`, and the 95th-percentile streak at 50% over 190 trades is ~12. Threshold ≤10 is conservative. Position sizing must be set knowing 10 consecutive 1R losses are possible. |
| RK-08 | OOS Sharpe vs. IS Sharpe | OOS ≥ **50%** of IS | Degradation ceiling; larger gap signals curve-fitting |
| RK-09 | Median time-to-recovery | ≤ **40 trading days** from the start of any drawdown | RK-06 constrains the maximum duration; this constrains the typical experience. Two systems can have identical maximum durations but dramatically different investor experiences if one recovers quickly on average and the other lingers at the low. |

---

## 7. Gap Risk and Entry Realism

Backtest entries are at T+1 open, not T close. Gap openings convert planned 1R losses into multiples. These criteria ensure the trade simulation reflects production reality.

| ID | Metric | Threshold | Notes |
|----|--------|-----------|-------|
| GR-01 | Average stop slippage | ≤ **0.5R** per stopped-out trade | Stop slippage = (planned stop price − actual exit at open) / planned risk; tolerate up to 0.5R additional loss on average from gap-downs through the stop |
| GR-02 | Worst-case single-trade loss | ≤ **3R** | Single trade loss above 3R signals a gap risk event; more than 3 such events in the backtest signals dangerous tail risk for the watchlist |
| GR-03 | Gap events count | ≤ **3** trades with loss > 2R | Count of trades where gap blow-through exceeded 2× planned risk |

---

## 8. Alpha and Independence

| ID | Metric | Threshold | Notes |
|----|--------|-----------|-------|
| AI-01 | Beta-adjusted alpha vs. SPY | > **0% annualised** | System must generate return above its passive market exposure; alpha ≤ 0 means the system is leveraged market beta with transaction costs added |
| AI-02 | Daily return correlation to SPY equity curve | ≤ **0.75** | Above 0.75: the equity curve is overwhelmingly driven by market direction, not signal selection |

---

## 9. Temporal Stability

A system that works in aggregate but fails every other year is not deployable. Calendar year evaluation is the coarsest required cut; regime stability (§11) provides the finer-grained cut. Both must pass independently — they test different failure modes.

| ID | Metric | Threshold | Notes |
|----|--------|-----------|-------|
| TS-01 | Per-calendar-year expectancy | No year **with ≥15 trades** with expectancy ≤ **0R** | A single year of negative expectancy is a failure — not averaged away. *(v1.2: years with <15 trades excluded — insufficient sample for annual evaluation; see §18 amendment log)* |
| TS-02 | Per-calendar-year Sharpe | No year **with ≥15 trades** below **−0.5** | One catastrophically bad year must not be masked by two good years. *(v1.2: same minimum-sample rationale as TS-01)* |
| TS-03 | All walk-forward OOS periods | All 3 periods show **positive** net expectancy | Not just aggregate OOS; each split independently |
| TS-04 | Walk-forward OOS Sharpe | ≥ **0.5** in at least 2 of 3 splits | One weak OOS period is acceptable; two signals structural fragility |
| TS-05 | Standard deviation of annual expectancy | ≤ **0.40R** | A lower-but-stable expectancy is preferable to a higher-but-volatile one. This criterion enforces that FSM's edge is consistent rather than concentrated in a few good years. Combined with TS-01 (floor at 0R) and RM-01 (average > +0.30R), this bounds annual outcomes to roughly the range [0R, +1.10R] across years. |

---

## 10. Transaction Cost Sensitivity

All backtest results must be re-run after applying the following standard cost model. Criteria RM-02 and RM-06 (net metrics) are evaluated on this adjusted basis.

| Cost component | Applied value | Justification |
|----------------|--------------|---------------|
| Commission | **$0.005 per share** | Conservative retail rate (Alpaca, Schwab, Fidelity) |
| Entry slippage | **0.05%** of entry price | Market order, liquid US large-cap equities |
| Exit slippage (stop hit) | **0.10%** of exit price | Stops execute under adverse conditions; wider spread assumed |
| Exit slippage (target hit) | **0.05%** of exit price | Limit order, favourable fill |

If net expectancy (RM-02) or net profit factor (RM-06) breach their thresholds after applying these costs, the system fails — even if gross metrics pass.

---

## 11. Regime Stability

| ID | Requirement | Threshold | Notes |
|----|-------------|-----------|-------|
| RS-01 | Regimes with positive expectancy | ≥ **2 of 4** regimes: BULL_TRENDING, BULL_VOLATILE, BEAR, SIDEWAYS | Regime classification from the market regime filter applied to backtest periods |
| RS-02 | Single-regime profit concentration | No single regime > **70%** of total net profit | System must not be a disguised single-regime bet |
| RS-03 | BULL_TRENDING confirmation | Must be one of the ≥ 2 passing regimes | The most common market regime; a system that fails in BULL_TRENDING is not deployable regardless of bear-market performance |
| RS-04 | BEAR regime behaviour | Expectancy in BEAR regime must be > **−0.50R** | Negative expectancy in bear markets is acceptable if bounded; unlimited downside is not |

---

## 12. Model-Level Requirements

FSM deploys two independent model classes (L, S). Each must be validated independently in addition to the combined evaluation. *(v1.2: reduced from three — T-model removed from scope.)*

| ID | Requirement | Threshold | Notes |
|----|-------------|-----------|-------|
| ML-01 | L model expectancy (L signals only) | > **0R** | Must be positive independently |
| ML-02 | ~~T model expectancy (REVERSAL only; FAILED_MOVE excluded)~~ | ~~> 0R~~ | *Removed in v1.2.* T-model removed from scope — see RM-04 and §18 amendment log. |
| ML-03 | S model expectancy (BREAKOUT; CONTINUATION informational) | > **0R** | Must be positive independently |
| ML-04 | Single-model profit concentration | No model > **80%** of total net profit | If L generates 90% of profit, T and S contribute nothing — FSM's model diversity claim is unvalidated |

---

## 13. Robustness Under Perturbation

This section tests whether FSM's edge is structural or parameter-sensitive. A system that passes all prior criteria at exact calibration values but collapses when those values are varied by ±10–20% is overfitted — a research result, not a deployable system.

**Method:** Re-run the full backtest varying exactly one parameter at a time (ceteris paribus) across the low and high variants below. Compute expectancy and Sharpe for each variant. Do not retune any other parameter when testing a variant.

**Parameters under test** (all defined in configuration and SSOT §4):

| Parameter | Baseline | Low variant | High variant | What it tests |
|-----------|----------|------------|--------------|---------------|
| `atr_stop_multiplier` | 1.5 | 1.2 | 1.8 | Stop placement sensitivity across all ATR-based signals |
| `reversal_rsi_threshold` | 35 | 30 | 40 | REVERSAL entry timing sensitivity |
| `reversal_dd52_threshold` | −0.30 | −0.25 | −0.35 | REVERSAL drawdown depth sensitivity |
| `pullback_band` | 0.04 | 0.03 | 0.05 | PULLBACK / MOMENTUM_SCALE_IN zone width |
| `breakout_vol_threshold` | 1.25 | 1.10 | 1.40 | BREAKOUT volume confirmation sensitivity |
| `sma_scale_in_band` | 0.02 | 0.015 | 0.025 | MOMENTUM_SCALE_IN band tightness |
| `max_hold_days` (backtest) | 20 | 15 | 25 | Holding period sensitivity |

Total variants: 7 parameters × 2 variants = **14 test runs**.

**Pass criteria:**

| ID | Criterion | Threshold | Notes |
|----|-----------|-----------|-------|
| RB-01 | Positive expectancy across variants | ≥ **10 of 14** parameter variants show positive net expectancy | Allows 4 marginal variants before failure; a fully robust system typically passes 12–14 |
| RB-02 | No catastrophic collapse | No single parameter variant produces net expectancy < **−0.20R** | A system with expectancy +0.30R at baseline that drops to −0.40R from one parameter change is structurally fragile regardless of RB-01 |
| RB-03 | Sharpe stability | Annualised Sharpe > **0.5** in ≥ 10 of 14 variants | A system that is Sharpe-positive only at the exact calibration values is not deployable |
| RB-04 | Dominant parameter sensitivity | No single parameter change reduces baseline expectancy by > **50%** | If moving `atr_stop_multiplier` from 1.5 to 1.8 drops expectancy from +0.30R to +0.12R, the edge is parameter-dependent, not structural |

**Interpretation guidance:** RB-01 through RB-04 failing consistently on the same parameter is informative. It identifies which parameter is load-bearing. That is not automatically a failure — some systems legitimately require precise calibration of one variable. The failure case is when the system is sensitive to several parameters simultaneously; that is overfitting.

---

## 14. Live Paper Trading Gates

These gates are evaluated after the backtest passes. Paper trading must complete before any real capital is deployed. The purpose is to verify live execution behaviour, not re-validate the signal engine.

| ID | Gate | Threshold | Notes |
|----|------|-----------|-------|
| PT-01 | Paper trading duration | ≥ **3 calendar months** of live, unattended daily runs | Consecutive months; a 2-week gap resets the clock |
| PT-02 | Pipeline reliability | ≥ **90%** of scheduled trading days ran successfully | Verifies scheduling and calendar guard in production |
| PT-03 | Data integrity in production | **Zero** signals executed with data integrity flags | Any flagged signal that ran in production is a failure |
| PT-04 | Paper period Sharpe | ≥ **0** (not negative) | Not a performance bar — confirms the live system is not systematically broken |
| PT-05 | Expectancy convergence | Paper expectancy within **±0.30R** of backtest expectancy | Larger divergence = live execution conditions differ materially from backtest assumptions |
| PT-06 | Audit chain integrity | `verify_hash_chain()` must pass on all paper-period audit records | Confirms the audit domain is intact end-to-end before real money is at risk |

---

## 15. Authorization Decision Framework

All criteria in §3–§14 are evaluated together. The decision is binary with one conditional path.

| Outcome | Condition | Action |
|---------|-----------|--------|
| **AUTHORIZED** | All pre-conditions (§3) pass AND all performance criteria (§4–§14) pass | Proceed to assisted execution at **minimum position size** for the first 30 live trades |
| **CONDITIONAL** | All pre-conditions pass AND expectancy (RM-01) ≥ +0.20R AND max drawdown (RK-03) ≤ 20% AND ≤ 3 non-fatal criteria fail | Documented exceptions only; proceed to **paper trading extension only** — not to live capital |
| **FAILED** | Any pre-condition fails OR expectancy ≤ 0R OR max drawdown > 25% | Full stop — diagnose signal logic before any re-evaluation |

**CONDITIONAL is not a path to live capital.** It is a path to extended paper trading with specific criteria on watch.

---

## 16. What to Do When a Criterion Fails

Do not adjust thresholds — diagnose root cause first.

| Failed criterion | Category | Most likely cause | Diagnostic first step |
|-----------------|----------|------------------|----------------------|
| Expectancy ≤ 0 | Framework | Thresholds wrong for watchlist, or overfitting | Review signal conditions (the if-statements), not thresholds |
| Win rate < 35% | Framework | Targets too ambitious relative to typical move | Review exit logic — not entry logic |
| REVERSAL win rate < 38% | Strategy | T model conditions miscalibrated for this watchlist | Review `reversal_rsi_threshold` and `reversal_dd52_threshold` together; consider whether T model suits watchlist composition |
| Profit concentration > 35% (RM-10) | Framework | A few outlier trades carrying the system | Check if the top-5 trades share a specific regime or signal type; system may work only in rare conditions |
| GREEN ≤ YELLOW expectancy (RM-08) | Framework | Signal hierarchy miscalibrated | Review MOMENTUM_SCALE_IN vs PULLBACK distinction; check band thresholds |
| Max DD > 20% | Framework | Position sizing too aggressive or signal clustering | Reduce `risk_per_trade_pct`; add regime filter earlier |
| Regime concentration > 70% (RS-02) | Framework | Single-regime bet | Label which regime it works in; only deploy in that regime; do not lower threshold |
| OOS/IS degradation > 50% | Framework | In-sample overfitting | Expand backtest period; reduce parameter count |
| Max consecutive losses > 10 | Framework | Signals cluster; no model diversification | Check whether L/S fire in correlated conditions; review model mix |
| Robustness failure (RB-01–RB-04) | Framework | Parameter-sensitive edge | Identify which parameter(s) are load-bearing; if >2 are, the system is overfit |
| Gap slippage > 0.5R (GR-01) | Framework | Gap-prone or illiquid tickers | Review watchlist composition; add liquidity filter |
| Alpha vs SPY ≤ 0 (AI-01) | Framework | Undifferentiated market beta | Review whether signals add information beyond SPY direction; regime filter may help |
| Expectancy std dev > 0.40R (TS-05) | Framework | Highly variable annual outcomes | Review whether regime filter would stabilise year-to-year results |

---

## 17. Relationship to Pipeline Phases

| Criteria section | Pipeline phase that enables it |
|-----------------|-------------------------------|
| PC-03 (integrity) | Data Integrity Layer |
| PC-04, PC-05, PC-06 (simulation correctness) | Backtesting Engine |
| §4–§9, §12 (all performance stats) | Backtesting + Signal Analytics |
| §11 (regime stability) | Market Regime Filter |
| §13 (robustness perturbation) | Backtesting Engine (parameterised runs) |
| GR-01–GR-03 (gap risk) | Backtesting Engine (intraday high/low simulation required) |
| AI-01, AI-02 (alpha, correlation) | Backtesting + Regime Filter (requires SPY equity curve) |
| §14 (paper gates) | Scheduled Run + Notifications |
| PT-06 (audit chain) | Audit Domain (implemented and active) |

---

## 18. Amendments Log

Any modification to a threshold after this document is first committed must be recorded here. No silent edits. The original value is preserved for reference.

| Date | Amendment by | Criterion ID | Old value | New value | Justification |
|------|-------------|-------------|-----------|-----------|---------------|
| 2026-05-30 | Review | v1.0 → v1.1 | — | Added RM-10, TS-05, RK-09, §13; annotated RK-07, RM-04, ML-02 | Post-review additions: profit concentration, expectancy stability, recovery time, robustness under perturbation, rationale documentation |
| 2026-06-16 | Douglas Owiye | Scope | L/T/S models | L/S models | T-model (REVERSAL) proven net-negative in all regimes across full §13 range (28-combination regime × parameter sweep); no viable T-model signal identified; PFE/BAC removed from watchlist |
| 2026-06-16 | Douglas Owiye | RM-04 | REVERSAL win ≥ 38% | Removed | T-model removed from scope (see Scope amendment above) |
| 2026-06-16 | Douglas Owiye | ML-02 | T exp > 0R | Removed | T-model removed from scope (see Scope amendment above) |
| 2026-06-16 | Douglas Owiye | SV-03 | ≥ 30 per model (L, T, S) | ≥ 30 per model (L, S) | T-model removed from scope |
| 2026-06-16 | Douglas Owiye | SV-02 | ≥ 30 per signal | ≥ 30 per signal; signals <10 trades excluded | Clarification: structurally rare signals excluded from pass/fail |
| 2026-06-16 | Douglas Owiye | TS-01 | No year ≤ 0R | No year with ≥15 trades ≤ 0R | Years with <15 trades lack statistical significance for annual evaluation |
| 2026-06-16 | Douglas Owiye | TS-02 | No year Sharpe < −0.5 | No year with ≥15 trades Sharpe < −0.5 | Same minimum-sample rationale as TS-01 |
| 2026-06-16 | Douglas Owiye | RK-07 | ≤ 8 consecutive | ≤ 10 consecutive | Re-derived from actual 50% win rate (original ≤8 from 35% floor); 95th-percentile streak at 50% is ~12; ≤10 is conservative |

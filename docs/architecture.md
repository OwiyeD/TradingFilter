# System Architecture

## Overview

TradingFilter is a single-machine, single-portfolio quantitative signal filtering system. It is designed for operational clarity over distributed complexity — every component can be read, tested, and audited in isolation.

The pipeline runs once per trading day, pre-market. It is deterministic: the same input data produces the same signals, verified by a SHA-256 execution hash stored in the audit record.

---

## Pipeline Stages

### Stage 0 — Calendar Guard

Before any I/O, the pipeline checks whether the requested date is a NYSE trading day (weekends + holidays). Non-trading days are skipped and logged. This prevents phantom signals and wasted API calls.

```
run_daily.py --date 2026-07-03
  → TradingCalendar.is_trading_day('2026-07-03') = False
  → [SKIP] 2026-07-03 is not a NYSE trading day. No data written.
```

### Stage 1 — Data Fetch

Price and volume data is fetched for all watchlist tickers. Primary source is EODHD (end-of-day); Yahoo Finance is the automatic fallback.

**Integrity checks applied to every ticker:**
- Minimum bar count (lookback ≥ 200 days)
- Split anomaly detection (price jump > 40% in one day)
- Stale data detection (last bar > 5 trading days old)
- Missing OHLCV fields

Tickers that fail integrity checks are excluded from signal generation and flagged in the audit record.

### Stage 2 — Indicator Computation

Technical indicators computed on the full price series:

| Indicator | Window | Purpose |
|---|---|---|
| SMA20 | 20 days | Short-term trend; entry condition anchor |
| SMA50 | 50 days | Medium-term trend alignment |
| SMA200 | 200 days | Long-term trend context |
| RSI | 14 days | Momentum confirmation |
| ATR | 14 days | Volatility; drives stop distance and position size |
| Rel.Vol | 20 days | Volume confirmation (today / 20-day avg) |
| Ret5 | 5 days | Short-term price momentum |
| DD52 | 252 days | Drawdown from 52-week high |

All indicators use only data up to and including bar T. No lookahead. Verified by unit tests in `tests/phase_4/test_no_lookahead.py`.

### Stage 3 — Regime Classification

Before signals are evaluated, the market regime is classified using SPY as the proxy.

```
BULL_TRENDING    SPY above SMA200; low realised vol; RSI 50-70
BULL_VOLATILE    SPY above SMA200; elevated realised vol or RSI >70
BEAR             SPY below SMA200 for ≥10 consecutive days
```

Regime gates which models may generate actionable signals:

| Model | Allowed Regimes |
|---|---|
| L (Long/Trend) | BULL_TRENDING only |
| S (Swing) | All regimes |
| T (Turnaround) | Removed from scope in v1.2 |

This gate is evaluated before signal detection. In a BEAR regime, L-model tickers receive no GREEN signal regardless of their individual conditions.

### Stage 4 — Signal Detection

Each ticker is evaluated against its assigned model's rule set. The output is one of:

| Action | Meaning |
|---|---|
| GREEN | Actionable setup — all entry conditions met |
| YELLOW | Forming or informational — conditions partially met |
| RED | No setup — actively discourages forced entry |

Every signal evaluation also produces a runner-up signal (second-closest matching pattern) and the specific condition that determined the primary output.

### Stage 5 — LLM Validation Gate

GREEN and YELLOW signals pass through an LLM validation gate. The model receives the signal data, indicator values, and earnings proximity. It returns:

- A confidence score
- A human-readable explanation of the setup
- Key risks (earnings, sector exposure, concentration)
- A gate outcome (VALID / INVALID / OVERRIDE)

The LLM output is stored in `signal_history` alongside the rule-based signal. It is advisory — it does not override the rule-based result.

### Stage 6 — Auto-Execution (Seven Circuit Breakers)

For portfolios in `auto` execution mode, GREEN signals are evaluated against seven circuit breakers in sequence. **All seven must pass** for an order to be submitted.

See [`docs/circuit-breakers.md`](circuit-breakers.md) for the full specification.

### Stage 7 — Audit Record

Every run produces an immutable audit record:

```
audit_run {
  run_id          UUID
  run_date        ISO date
  run_timestamp   ISO-8601 UTC
  trigger_source  SCHEDULED | MANUAL
  watchlist_hash  SHA-256 of watchlist config
  signal_count    total tickers evaluated
  green_count     GREEN signals
  market_regime   BULL_TRENDING | BULL_VOLATILE | BEAR | UNKNOWN
  execution_hash  SHA-256 of all signal outputs
  prev_run_hash   SHA-256 of previous audit record (chain)
  errors_json     per-ticker errors, if any
}
```

The `execution_hash` is a deterministic fingerprint of all signal outputs for this run. The `prev_run_hash` links each record to its predecessor, forming a tamper-evident chain.

---

## Operator Dashboard

A single-file browser application (`dashboard_web.html`) provides the operator view. It loads all data synchronously at page init via the FastAPI backend, then renders using a lightweight declarative component framework.

**Tabs:**
- **Signal Board** — today's signals with trade parameters, LLM explanation, and gate outcome for each ticker
- **Journal** — open and closed trade history with R-multiple tracking
- **PT-01 Health** — live hypothesis tracking against acceptance criteria
- **Reconciliation** — journal vs broker position diff with seven circuit breaker status
- **Portfolios** — account configuration and regime gate overview
- **Docs** — governance documents, glossary, decision log

---

## Data Storage

Single SQLite database (`data/platform.db`). No ORM. All SQL lives in typed repository functions under `src/repositories/`. Seven tables — see [`docs/database-schema.md`](database-schema.md).

SQLite was chosen deliberately: it is embeddable, file-portable, zero-maintenance, and fully queryable for audit purposes. At single-portfolio scale, there is no operational reason for a server database.

---

## Scheduling

The pipeline is scheduled via Windows Task Scheduler (local deployment) to run at 09:35 ET — five minutes after NYSE open. This ensures:

- Market is open when the auto-execute circuit breaker evaluates `is_market_open()`
- Previous day's EOD data from EODHD is fully settled (available after 16:00 ET / 20:00 UTC)
- Bracket orders reach Alpaca during the regular session

`_last_settled_trading_day()` determines which date's data to process. It rolls back over weekends and NYSE holidays using `pandas_market_calendars`.

---

## Technology Stack

| Layer | Technology | Reason |
|---|---|---|
| Language | Python 3.13 | Ecosystem depth for quant work |
| Data | EODHD + yfinance | Reliable EOD; automatic fallback |
| Database | SQLite | Embeddable, zero-maintenance, audit-portable |
| API | FastAPI | Lightweight; async-capable; auto-validation |
| Dashboard | Vanilla JS (DC framework) | No build step; single-file deployable |
| Broker | Alpaca Markets API | Paper trading with real bracket order mechanics |
| Calendar | pandas_market_calendars | Authoritative NYSE holiday schedule |
| LLM | Claude (Anthropic) | Explanation and confidence scoring |
| CI | GitHub Actions | Automated test suite on every push |
| Scheduling | Windows Task Scheduler | Local deployment; cron-equivalent |

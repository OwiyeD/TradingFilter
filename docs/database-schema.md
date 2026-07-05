# Database Schema

Single SQLite database (`data/platform.db`). All timestamps in ISO-8601 UTC. No ORM — raw SQL through typed repository functions in `src/repositories/`. Schema migrations are additive only (no destructive changes during PT-01).

---

## Tables

### `portfolios`

One row per trading portfolio. The system is multi-portfolio capable; PT-01 runs a single `default` portfolio.

| Column | Type | Description |
|---|---|---|
| `portfolio_id` | TEXT PK | Unique identifier (`default`) |
| `name` | TEXT | Display name |
| `currency` | TEXT | `USD` |
| `market` | TEXT | `US` |
| `account_size` | REAL | Notional account size for position sizing |
| `risk_pct` | REAL | Risk per trade as fraction of account (e.g. `0.01` = 1%) |
| `max_heat` | REAL | Maximum simultaneous open exposure (e.g. `0.06` = 6%) |
| `watchlist_path` | TEXT | Path to YAML watchlist; NULL = global default |
| `broker` | TEXT | `alpaca` |
| `execution_mode` | TEXT | `auto` \| `manual` \| `paper` |
| `is_active` | INTEGER | 1 = active |
| `created_at` | TEXT | ISO-8601 UTC |
| `updated_at` | TEXT | ISO-8601 UTC |

---

### `signal_history`

One row per ticker per run. The primary analytical table — contains every signal ever generated.

| Column | Type | Description |
|---|---|---|
| `id` | INTEGER PK | Auto-increment |
| `run_id` | TEXT | FK → `audit_runs.run_id` |
| `portfolio_id` | TEXT | FK → `portfolios.portfolio_id` |
| `run_date` | TEXT | Date the signal was generated (`YYYY-MM-DD`) |
| `ticker` | TEXT | Equity ticker |
| `model` | TEXT | `L` \| `S` \| `T` |
| `signal` | TEXT | Named signal (e.g. `MOMENTUM_ENTRY_IN`, `TIMING_NOT_OK`) |
| `runner_up` | TEXT | Second-closest signal pattern |
| `action` | TEXT | `GREEN` \| `YELLOW` \| `RED` |
| `close` | REAL | Closing price on `run_date` |
| `sma20` | REAL | 20-day simple moving average |
| `sma50` | REAL | 50-day simple moving average |
| `rsi` | REAL | 14-day RSI |
| `rel_vol` | REAL | Relative volume (today / 20-day avg) |
| `dd52` | REAL | Drawdown from 52-week high (fraction) |
| `ret5` | REAL | 5-day price return (fraction) |
| `atr` | REAL | 14-day Average True Range |
| `metrics_json` | TEXT | Full indicator snapshot as JSON |
| `llm_result` | TEXT | LLM gate outcome |
| `llm_explanation` | TEXT | LLM-generated explanation text |
| `validation_result` | TEXT | Structured validation output JSON |
| `execution_hash` | TEXT | Hash of this row's signal output |
| `created_at` | TEXT | ISO-8601 UTC |

---

### `audit_runs`

One row per pipeline execution. Forms a hash-chained tamper-evident log.

| Column | Type | Description |
|---|---|---|
| `run_id` | TEXT PK | UUID |
| `portfolio_id` | TEXT | FK → `portfolios.portfolio_id` |
| `run_date` | TEXT | Trading date processed (`YYYY-MM-DD`) |
| `run_timestamp` | TEXT | Wall-clock time the pipeline ran (ISO-8601 UTC) |
| `trigger_source` | TEXT | `SCHEDULED` \| `MANUAL` |
| `watchlist_hash` | TEXT | SHA-256 of the watchlist YAML at run time |
| `signal_count` | INTEGER | Total tickers evaluated |
| `green_count` | INTEGER | GREEN signals generated |
| `yellow_count` | INTEGER | YELLOW signals generated |
| `red_count` | INTEGER | RED signals generated |
| `market_regime` | TEXT | `BULL_TRENDING` \| `BULL_VOLATILE` \| `BEAR` \| `UNKNOWN` |
| `execution_hash` | TEXT | SHA-256 of all signal outputs for this run |
| `prev_run_hash` | TEXT | SHA-256 of previous `audit_runs` row (chain link) |
| `errors_json` | TEXT | Per-ticker fetch/compute errors, if any |
| `created_at` | TEXT | ISO-8601 UTC |

**Why hash chaining?** Each `prev_run_hash` is the SHA-256 of the previous audit record's content. Retroactively altering any historical run would break every subsequent chain link — making tampering detectable without a blockchain.

---

### `trades`

One row per trade from open to close. R-multiple computed at exit.

| Column | Type | Description |
|---|---|---|
| `trade_id` | TEXT PK | UUID |
| `portfolio_id` | TEXT | FK → `portfolios.portfolio_id` |
| `ticker` | TEXT | Equity ticker |
| `signal_run_date` | TEXT | Date of the originating signal |
| `signal_type` | TEXT | Signal that triggered entry |
| `action_colour` | TEXT | `GREEN` \| `YELLOW` |
| `entry_date` | TEXT | Date of fill |
| `entry_price` | REAL | Actual fill price |
| `position_size` | INTEGER | Number of shares |
| `stop_price` | REAL | Protective stop (2×ATR below entry) |
| `target_1` | REAL | Profit target (2R above entry) |
| `exit_date` | TEXT | NULL if still open |
| `exit_price` | REAL | Exit fill price |
| `exit_reason` | TEXT | `STOP_HIT` \| `TARGET_1` \| `MAX_HOLD` \| `MANUAL` |
| `pnl_dollars` | REAL | Realised P&L |
| `r_multiple` | REAL | `(exit - entry) / (entry - stop)` — size-neutral score |
| `notes` | TEXT | Free text audit notes |
| `created_at` | TEXT | ISO-8601 UTC |

---

### `orders`

One row per order submission attempt. Includes rejected orders for full audit trail.

| Column | Type | Description |
|---|---|---|
| `order_id` | TEXT PK | UUID |
| `broker_order_id` | TEXT | Alpaca-assigned order ID (NULL until submitted) |
| `portfolio_id` | TEXT | FK → `portfolios.portfolio_id` |
| `trade_id` | TEXT | FK → `trades.trade_id` |
| `ticker` | TEXT | Equity ticker |
| `order_type` | TEXT | `MARKET` \| `LIMIT` |
| `side` | TEXT | `BUY` \| `SELL` |
| `quantity` | INTEGER | Shares |
| `stop_loss_price` | REAL | Stop leg of bracket order |
| `take_profit_price` | REAL | Target leg of bracket order |
| `status` | TEXT | `PENDING` \| `FILLED` \| `REJECTED` \| `CANCELLED` |
| `submitted_at` | TEXT | ISO-8601 UTC |
| `filled_at` | TEXT | ISO-8601 UTC |
| `filled_price` | REAL | Actual fill price |
| `rejection_reason` | TEXT | Alpaca rejection message, if any |
| `execution_mode` | TEXT | `auto` \| `manual` |
| `pre_trade_result` | TEXT | Circuit breaker evaluation result JSON |
| `created_at` | TEXT | ISO-8601 UTC |

---

### `broker_positions`

Snapshot of live broker positions, synced on each pipeline run.

| Column | Type | Description |
|---|---|---|
| `id` | INTEGER PK | Auto-increment |
| `portfolio_id` | TEXT | FK → `portfolios.portfolio_id` |
| `ticker` | TEXT | Equity ticker |
| `qty` | INTEGER | Current shares held at broker |
| `avg_entry_price` | REAL | Volume-weighted average entry |
| `current_price` | REAL | Price at time of sync |
| `unrealised_pnl` | REAL | Mark-to-market P&L |
| `market_value` | REAL | `qty × current_price` |
| `synced_at` | TEXT | ISO-8601 UTC of last sync |

Unique constraint on `(portfolio_id, ticker)` — one row per position. Updated in-place on each sync (not append-only).

---

### `run_metadata`

Per-run market context snapshot for regime and volatility tracking.

| Column | Type | Description |
|---|---|---|
| `run_id` | TEXT PK | FK → `audit_runs.run_id` |
| `portfolio_id` | TEXT | FK → `portfolios.portfolio_id` |
| `run_date` | TEXT | Trading date |
| `market_regime` | TEXT | Classified regime |
| `vix_close` | REAL | VIX closing level |
| `spy_rsi` | REAL | SPY 14-day RSI |
| `spy_ret5` | REAL | SPY 5-day return |
| `spy_realised_vol_20d` | REAL | SPY 20-day realised volatility |
| `tickers_fetched` | INTEGER | Data fetch success count |
| `green_count` | INTEGER | Redundant with `audit_runs`; retained for join convenience |
| `orders_submitted` | INTEGER | Orders sent to broker this run |
| `orders_filled` | INTEGER | Orders confirmed filled this run |
| `created_at` | TEXT | ISO-8601 UTC |

---

## Design Principles

**No foreign key enforcement at the DB level** (SQLite default). Referential integrity is enforced at the application layer — repositories validate before insert.

**Append-only for audit tables.** `audit_runs`, `signal_history`, `orders`, and `trades` are never updated after the initial write (exits update `trades` rows, but the trade record itself persists). `broker_positions` is the only truly mutable table.

**No NULL for required fields.** Schema uses `NOT NULL` with defaults. A missing value is represented as `0` or `''`, not `NULL`, except for optional fields explicitly designed to be nullable (e.g. `exit_date`, `rejection_reason`).

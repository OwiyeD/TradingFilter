-- TradingFilter Platform Database Schema
-- SQLite 3.x  |  All timestamps ISO-8601 UTC  |  No ORM
-- See docs/database-schema.md for full field descriptions

CREATE TABLE portfolios (
    portfolio_id    TEXT    NOT NULL PRIMARY KEY,
    name            TEXT    NOT NULL UNIQUE,
    owner           TEXT,
    currency        TEXT    NOT NULL DEFAULT 'USD',
    market          TEXT    NOT NULL DEFAULT 'US',
    account_size    REAL,
    risk_pct        REAL    NOT NULL DEFAULT 0.01,
    max_heat        REAL    NOT NULL DEFAULT 0.06,
    watchlist_path  TEXT,
    broker          TEXT    NOT NULL DEFAULT 'paper',
    execution_mode  TEXT    NOT NULL DEFAULT 'manual',
    is_active       INTEGER NOT NULL DEFAULT 1,
    created_at      TEXT    NOT NULL,
    updated_at      TEXT    NOT NULL
);

CREATE TABLE audit_runs (
    run_id          TEXT    NOT NULL PRIMARY KEY,
    portfolio_id    TEXT    NOT NULL DEFAULT 'default'
                            REFERENCES portfolios(portfolio_id),
    run_date        TEXT    NOT NULL,
    run_timestamp   TEXT    NOT NULL,
    trigger_source  TEXT    NOT NULL DEFAULT 'MANUAL',
    watchlist_hash  TEXT    NOT NULL DEFAULT '',
    signal_count    INTEGER,
    green_count     INTEGER,
    yellow_count    INTEGER,
    red_count       INTEGER,
    market_regime   TEXT,
    report_path     TEXT,
    execution_hash  TEXT    NOT NULL DEFAULT '',
    prev_run_hash   TEXT,
    errors_json     TEXT,
    created_at      TEXT    NOT NULL
);

CREATE TABLE signal_history (
    id              INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    run_id          TEXT    NOT NULL,
    portfolio_id    TEXT    NOT NULL DEFAULT 'default'
                            REFERENCES portfolios(portfolio_id),
    run_date        TEXT    NOT NULL,
    ticker          TEXT    NOT NULL,
    model           TEXT    NOT NULL,
    signal          TEXT    NOT NULL,
    runner_up       TEXT,
    action          TEXT    NOT NULL,
    close           REAL,
    sma20           REAL,
    sma50           REAL,
    rsi             REAL,
    rel_vol         REAL,
    dd52            REAL,
    ret5            REAL,
    atr             REAL,
    metrics_json    TEXT    NOT NULL DEFAULT '{}',
    llm_result      TEXT,
    llm_explanation TEXT,
    validation_result TEXT,
    execution_hash  TEXT,
    created_at      TEXT    NOT NULL
);

CREATE TABLE trades (
    trade_id        TEXT    NOT NULL PRIMARY KEY,
    portfolio_id    TEXT    NOT NULL DEFAULT 'default'
                            REFERENCES portfolios(portfolio_id),
    ticker          TEXT    NOT NULL,
    signal_run_date TEXT,
    signal_type     TEXT,
    action_colour   TEXT,
    entry_date      TEXT,
    entry_price     REAL,
    position_size   INTEGER,
    stop_price      REAL,
    target_1        REAL,
    target_2        REAL,
    exit_date       TEXT,
    exit_price      REAL,
    exit_reason     TEXT,
    pnl_dollars     REAL,
    r_multiple      REAL,
    notes           TEXT,
    created_at      TEXT    NOT NULL
);

CREATE TABLE orders (
    order_id            TEXT    NOT NULL PRIMARY KEY,
    broker_order_id     TEXT,
    portfolio_id        TEXT    NOT NULL DEFAULT 'default'
                                REFERENCES portfolios(portfolio_id),
    trade_id            TEXT    REFERENCES trades(trade_id),
    ticker              TEXT    NOT NULL,
    order_type          TEXT    NOT NULL DEFAULT 'MARKET',
    side                TEXT    NOT NULL DEFAULT 'BUY',
    quantity            INTEGER NOT NULL DEFAULT 0,
    limit_price         REAL,
    stop_loss_price     REAL,
    take_profit_price   REAL,
    status              TEXT    NOT NULL DEFAULT 'PENDING',
    submitted_at        TEXT,
    filled_at           TEXT,
    filled_price        REAL,
    filled_qty          INTEGER,
    rejection_reason    TEXT,
    execution_mode      TEXT    NOT NULL DEFAULT 'manual',
    pre_trade_result    TEXT,
    created_at          TEXT    NOT NULL
);

CREATE TABLE broker_positions (
    id              INTEGER NOT NULL PRIMARY KEY AUTOINCREMENT,
    portfolio_id    TEXT    NOT NULL DEFAULT 'default'
                            REFERENCES portfolios(portfolio_id),
    ticker          TEXT    NOT NULL,
    qty             INTEGER NOT NULL DEFAULT 0,
    avg_entry_price REAL    NOT NULL DEFAULT 0.0,
    current_price   REAL,
    unrealised_pnl  REAL,
    market_value    REAL,
    synced_at       TEXT    NOT NULL,
    UNIQUE (portfolio_id, ticker)
);

CREATE TABLE run_metadata (
    run_id              TEXT    NOT NULL PRIMARY KEY,
    portfolio_id        TEXT    NOT NULL DEFAULT 'default',
    run_date            TEXT    NOT NULL,
    market_regime       TEXT,
    vix_close           REAL,
    spy_rsi             REAL,
    spy_ret5            REAL,
    spy_realised_vol_20d REAL,
    data_errors         INTEGER NOT NULL DEFAULT 0,
    tickers_fetched     INTEGER NOT NULL DEFAULT 0,
    green_count         INTEGER NOT NULL DEFAULT 0,
    orders_submitted    INTEGER NOT NULL DEFAULT 0,
    orders_filled       INTEGER NOT NULL DEFAULT 0,
    orders_rejected     INTEGER NOT NULL DEFAULT 0,
    avg_fill_latency_ms REAL,
    created_at          TEXT    NOT NULL
);

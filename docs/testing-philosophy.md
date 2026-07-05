# Testing Philosophy

## Principle

Tests exist to catch regressions and verify invariants — not to hit a coverage number. The most valuable tests in a quantitative system are the ones that verify correctness of the signal logic, not the ones that mock an external API and assert it was called.

---

## Test Pyramid

```
         ┌─────────────────┐
         │  Integration    │  ~15 tests
         │  DB + broker    │  Real SQLite; Alpaca sandbox
         └────────┬────────┘
         ┌────────┴────────┐
         │  Unit — logic   │  ~150 tests
         │  Pure functions │  No I/O; fully deterministic
         └────────┬────────┘
         ┌────────┴────────┐
         │  Invariant      │  ~30 tests
         │  No-lookahead   │  Golden-file signal stability
         │  Hash-chain     │  Audit integrity
         └─────────────────┘
```

---

## What Gets Tested

### Signal correctness (unit)

Each signal condition is a pure function of indicator values. Tests supply fixed indicator data and assert the exact signal output. No price data fetching, no DB, no randomness.

```python
def test_momentum_entry_green():
    row = make_row(close=105, sma20=100, sma50=90, sma200=80,
                   rsi=58, relvol=1.3, ret5=2.5, atr=3.0)
    result = detect(row, model='L', regime='BULL_TRENDING')
    assert result['action'] == 'GREEN'
    assert result['signal'] == 'MOMENTUM_ENTRY_IN'

def test_regime_gate_blocks_l_model_in_bear():
    row = make_row(close=105, sma20=100, ...)   # would be GREEN in BULL
    result = detect(row, model='L', regime='BEAR')
    assert result['action'] == 'RED'
```

### No-lookahead (invariant)

The single most important correctness property for a backtesting system: indicator value at bar T must use only data from bars 0..T.

```python
def test_no_lookahead_sma20():
    # Build a price series where bars T+1..T+N are artificially inflated
    prices = [100] * 300 + [999] * 50
    indicators_at_T = compute(prices[:300])
    indicators_full = compute(prices)
    # SMA20 at bar 300 must be identical regardless of future prices
    assert indicators_at_T['sma20'][-1] == indicators_full['sma20'][299]
```

### Circuit breaker (unit)

The `should_auto_execute()` function is pure — it takes a `CircuitState` snapshot and returns a result. Tests construct explicit states and assert exact breaker outcomes.

```python
def test_daily_loss_limit_blocks_at_threshold():
    state = CircuitState(
        account_equity=100_000,
        daily_realised_pnl=-2_100,   # > 2% loss
        ...
    )
    result = should_auto_execute(signal_row, portfolio, state)
    assert not result.allowed
    assert 'DAILY_LOSS_LIMIT' in result.triggered

def test_all_breakers_pass():
    state = CircuitState(
        account_equity=100_000,
        daily_realised_pnl=0,
        weekly_drawdown_pct=0,
        current_heat=0.02,
        regime='BULL_TRENDING',
        next_earnings_date=None,
        market_open=True,
        recent_auto_order_times=[],
    )
    result = should_auto_execute(green_signal, portfolio, state)
    assert result.allowed
    assert result.triggered == []
```

### Calendar (unit)

`_last_settled_trading_day()` is tested against all known edge cases: weekends, NYSE holidays, the 20:00 UTC EOD boundary.

```python
def test_july3_holiday_skips_to_july2():
    # July 3 2026 is NYSE holiday (July 4 observed)
    with mock_utc("2026-07-03T09:00:00"):
        result = _last_settled_trading_day()
    assert result == date(2026, 7, 2)

def test_monday_post_holiday_weekend_returns_prior_thursday():
    # Monday July 6: step back to Sunday (skip) → Saturday (skip)
    # → Friday July 3 (holiday, skip) → Thursday July 2
    with mock_utc("2026-07-06T09:00:00"):
        result = _last_settled_trading_day()
    assert result == date(2026, 7, 2)
```

### Golden-file signal stability (regression)

A fixed price dataset is run through the full indicator + signal pipeline. The output is compared against a stored golden file. Any change to the signal engine — intentional or not — breaks this test.

```
tests/golden/
    signal_output_2026_01_15.json   ← frozen expected output
    signal_output_2026_03_10.json
    ...
```

This is not about whether the signals are good — it is about whether the signals changed without someone deciding they should change.

### Database integration (integration)

Core repository functions are tested against a real in-memory SQLite database (not mocked). The test creates the schema, writes records, reads them back, and asserts correctness.

```python
def test_audit_chain_links_correctly(tmp_db):
    run_id_1 = str(uuid4())
    write_audit_record(tmp_db, run_id_1, ...)
    run_id_2 = str(uuid4())
    write_audit_record(tmp_db, run_id_2, prev_run_id=run_id_1, ...)
    record_2 = read_audit_record(tmp_db, run_id_2)
    assert record_2['prev_run_hash'] == sha256_of(record_1)
```

---

## What We Do Not Test

**We do not mock the database** for repository tests. If the SQL is wrong, the test fails on real SQLite — not on a mock that returns whatever we told it to return. This is a deliberate choice. The previous project (not this one) had mocked DB tests that passed while a production migration was broken.

**We do not test live broker connectivity** in CI. The Alpaca paper API is tested manually in a sandbox environment. Automated tests for the broker layer test the request formation and response parsing, not the live endpoint.

**We do not test proprietary signal logic in this public repository.** The examples above show the testing pattern; the actual conditions under test are in the private repository.

---

## CI Pipeline

Every push runs the full test suite. See [`.github/workflows/ci.yml`](../.github/workflows/ci.yml).

```
pytest tests/ -v
  ├── tests/phase_0/    data integrity, calendar guard
  ├── tests/phase_1/    indicator computation, no-lookahead
  ├── tests/phase_2/    signal detection (unit)
  ├── tests/phase_3/    regime classification
  ├── tests/phase_4/    LLM gate, validation
  ├── tests/phase_5/    OMS, order management
  ├── tests/phase_6/    circuit breakers, auto-execute
  └── tests/            cross-cutting: calendar, audit chain, golden files
```

Test suite target: all tests pass on every push to DEV and PROD. No exceptions gated by `@pytest.mark.skip` in production branches.

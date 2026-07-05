# Circuit Breaker System

Before any order reaches the broker, it must pass seven sequential checks. All seven must clear. A single failure blocks the order and logs the specific breaker that triggered.

This is the last safety layer before capital is at risk.

---

## The Seven Breakers

| # | Name | Condition | Blocks |
|---|---|---|---|
| 1 | `BROKER_CONNECTIVITY` | NYSE regular session must be open (09:30–16:00 ET); broker API must respond | All orders |
| 2 | `DAILY_LOSS_LIMIT` | Realised P&L today must be > −2% of account equity | All orders |
| 3 | `WEEKLY_DRAWDOWN` | Portfolio must not be down > 5% from Monday open | All orders |
| 4 | `MAX_HEAT` | Open position exposure must be < `max_heat` (6%) | All orders |
| 5 | `REGIME_BEAR_L_MODEL` | BEAR regime blocks L-model orders | L-model only |
| 6 | `EARNINGS_PROXIMITY` | Earnings within 2 calendar days blocks that ticker | Per-ticker |
| 7 | `RUNAWAY_DETECTION` | > 5 auto-orders submitted in any 10-minute window | All orders |

---

## Design Rationale

**Breaker 1 (Connectivity):** Orders submitted when the market is closed either fail or execute at the open the next day at an unknown price. The system is designed to execute at a specific session, not at an arbitrary future open. If connectivity fails mid-session, the order is not retried.

**Breaker 2 (Daily loss limit):** A −2% day triggers a full stop. This is not a sophisticated loss control — it is a sanity check against a system malfunction that generates multiple losing orders in sequence. Normal losing days do not approach 2% with 1% risk-per-trade sizing.

**Breaker 3 (Weekly drawdown):** A −5% week suggests either strategy breakdown or adverse market conditions. Weekly resets (Monday open reference) prevent a bad Monday from affecting the rest of the week.

**Breaker 4 (Max heat):** Total open exposure is capped at 6% of account. With 1% risk per trade and a 2×ATR stop, a single position's notional is typically 5–20% of account (depending on ATR/price ratio). At 6% heat, the system holds at most 1–2 concurrent positions under normal conditions.

**Breaker 5 (Regime/L-model gate):** L-model (Long/Trend) is not designed for bear markets. Historical L-model BEAR trades ran at negative expectancy. This breaker is a runtime enforcement of the regime gate set in the portfolio configuration.

**Breaker 6 (Earnings proximity):** Earnings introduce gap risk that the ATR-based stop cannot protect against. A 2-day window means the system will not enter a new position within 2 days of a scheduled earnings release for that ticker.

**Breaker 7 (Runaway detection):** If something goes wrong — a loop, a misconfigured watchlist, a corrupted signal run — and the system tries to submit more than 5 orders in 10 minutes, it halts. This is a last-resort protection against runaway automated behaviour.

---

## Implementation Pattern

```python
# Abstract interface (implementation is private)

@dataclass
class CircuitState:
    account_equity:          float
    daily_realised_pnl:      float    # negative = loss
    weekly_drawdown_pct:     float    # fraction; negative = down
    current_heat:            float    # open exposure / equity
    regime:                  str
    next_earnings_date:      Optional[str]   # YYYY-MM-DD or None
    market_open:             bool
    recent_auto_order_times: list[str]       # ISO timestamps

@dataclass
class CircuitBreakerResult:
    allowed:   bool
    triggered: list[str]   # breaker names that fired
    warnings:  list[str]

def should_auto_execute(
    signal_row:    dict,
    portfolio:     dict,
    circuit_state: CircuitState,
) -> CircuitBreakerResult:
    """
    Evaluate all seven circuit breakers.
    Returns CircuitBreakerResult.allowed = True only when all pass.
    Pure function — no side effects, fully unit-testable.
    """
    ...
```

The evaluation function is **pure** — it takes a snapshot of system state and returns a result. It has no side effects and does not access the database or broker. This makes it completely unit-testable without mocking infrastructure.

---

## Audit Integration

Every circuit breaker evaluation is stored in `orders.pre_trade_result` as a JSON object:

```json
{
  "allowed": false,
  "triggered": ["BROKER_CONNECTIVITY"],
  "warnings": [],
  "evaluated_at": "2026-07-02T20:31:44.123Z"
}
```

When an order is blocked, the order record is written with `status = 'PENDING'` and the pre-trade result, rather than being silently discarded. This means every GREEN signal generates an audit trail entry regardless of whether it reached the broker.

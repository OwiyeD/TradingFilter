# Incident Log

Every operational failure, anomaly, or near-miss is recorded here. Document first, patch second.

This log is part of the PT-01 evidence package. Its purpose is not to hide problems — it is to demonstrate that the system has robust failure detection and an honest accounting of what went wrong and why.

---

| Date | Severity | Description | Root Cause | Fix | PT-01 Impact |
|---|---|---|---|---|---|
| 2026-06-25 | LOW | Data provider returns HTTP 402 for all tickers | API key quota exhausted during initial setup | Yahoo Finance fallback activated automatically | None — fallback worked as designed |
| 2026-06-25 | MEDIUM | Auto-execute order rejected: qty=0 | Risk-per-trade configuration missing from portfolio record; computed as zero | Fixed: compute `risk_dollars = account_size × risk_pct` at pipeline init | Pre-PT-01 (fixed before freeze) |
| 2026-06-25 | MEDIUM | Auto-execute order rejected: sub-penny pricing | Alpaca rejects prices with more than 2 decimal places; stop and target submitted with full float precision | Fixed: `round(price, 2)` applied before submission | Pre-PT-01 (fixed before freeze) |
| 2026-06-25 | LOW | Unicode crash on Windows console | Arrow (→) and emoji characters in print statements; Windows codepage cannot encode them | Fixed: replaced with ASCII equivalents throughout | Pre-PT-01 (fixed before freeze) |
| 2026-06-25 | INFO | Test notification email sent with placeholder tickers | Notification test suite sends real SMTP email to verify delivery | Expected behaviour — not a production signal | None |
| 2026-06-25 | MEDIUM | Open position existed at broker but not in journal | Position opened manually before PT-01 started; reconciliation process detected the discrepancy | Journal entry auto-created; trade parameters backfilled from the FILLED order record | Position correctly tracked; R-multiple will be valid at exit |
| 2026-06-25 | MEDIUM | First paper trade sized at 1/10th of intended notional | `account_size` configured as $10,000 instead of $100,000 (actual Alpaca paper account); 4 shares instead of ~48 | Corrected `account_size` to $100,000 on 2026-07-04 | INTC is a sizing outlier: R-multiple at exit is valid (size-neutral ratio); forward expectancy calculation unaffected. Noted for evidence package transparency |
| 2026-07-02 | INFO | GREEN signal not executed — market closed at pipeline run time | Pipeline was running at 20:31 UTC on old schedule (11:30 PM local); NYSE closes at 20:00 UTC. BROKER_CONNECTIVITY circuit breaker correctly blocked execution | Rescheduled daily run to 09:35 ET (13:35 UTC) — 5 minutes after NYSE open | None — circuit breaker worked as designed. First real execution window opens following week |
| 2026-07-03 | INFO | Pipeline re-ran previous day's data on NYSE holiday | `_last_settled_trading_day()` correctly rolled back to prior Thursday; July 3 was a NYSE holiday (July 4 observed) with no EOD data | No fix during PT-01 freeze. NYSE holiday awareness added to research branch using `pandas_market_calendars` | No signals or orders lost — following Monday's signals will be processed on Tuesday |

---

## Reading This Log

**Severity levels:**

| Level | Meaning |
|---|---|
| INFO | Noteworthy operational event; no adverse impact |
| LOW | Minor anomaly; workaround available; no data loss |
| MEDIUM | Meaningful malfunction; required a fix; PT-01 impact assessed |
| HIGH | Significant failure; PT-01 data integrity affected |
| CRITICAL | System unable to run; PT-01 paused |

No HIGH or CRITICAL incidents recorded as of 2026-07-06.

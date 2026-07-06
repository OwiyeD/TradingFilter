# TradingFilter — Quantitative Signal Filtering System

A systematic, rules-based equity signal filtering platform built for rigorous validation before capital deployment. This repository is the **engineering portfolio** — architecture, governance, validation protocol, and audit framework. Proprietary signal logic and execution code are not published.

> **PT-01 Status:** Live paper trading validation in progress on Alpaca · Started 2026-06-25 · 90-day protocol

---

## What This Is

TradingFilter is an end-to-end quantitative trading infrastructure project. It covers the full stack from raw price data to governed live execution:

- **Signal filtering** across a curated watchlist using rule-based technical models
- **Regime classification** that gates which models may trade under which market conditions
- **Automated execution** via a seven-gate circuit breaker system before any order is submitted
- **Audit-first design** — every run is hashed, every decision is logged, every parameter change requires a written amendment
- **Formal validation protocol** (PT-01) — 90 days of paper trading against pre-committed acceptance criteria before any real capital is risked

The differentiator is not the alpha model. It is the discipline with which the system is built, governed, and validated.

---

## Architecture

```mermaid
flowchart TD
    subgraph Data["Data Layer"]
        A[EODHD / Yahoo Finance] --> B[Price & Fundamentals Fetcher]
        B --> C[Integrity Check\nstale · split · missing]
    end

    subgraph Signal["Signal Layer"]
        C --> D[Indicator Engine\nSMA · RSI · ATR · RelVol · Ret5]
        D --> E[Signal Engine\nRule-based model dispatch]
        E --> F[LLM Validation Gate\nconf · explanation · key risks]
    end

    subgraph Regime["Regime Layer"]
        G[SPY OHLCV] --> H[Regime Classifier\nBULL_TRENDING · BULL_VOLATILE · BEAR]
        H --> I{Regime Gate\nL-model: BULL_TRENDING only}
    end

    subgraph Execution["Execution Layer"]
        I --> J[Circuit Breakers × 7\nconnectivity · loss limit · heat\nregime · earnings · runaway]
        J --> K[OMS\norder creation · submission]
        K --> L[Alpaca Paper Broker\nbracket order: entry + stop + target]
    end

    subgraph Audit["Audit Layer"]
        F --> M[(SQLite\nplatform.db)]
        L --> M
        M --> N[Audit Run Record\nwatchlist hash · signal hash\nexecution hash · prev run chain]
        N --> O[Operator Dashboard\nSignal Board · PT-01 Health\nReconciliation · Governance]
    end

    subgraph Validation["PT-01 Validation"]
        O --> P[H1: Forward Expectancy\nvs backtest benchmark]
        O --> Q[H2: Execution Integrity\nfill rate · latency]
        O --> R[H3: Operational Uptime\n≥90% scheduled runs]
    end
```

---

## Key Engineering Decisions

| Decision | Rationale |
|---|---|
| Pre-committed acceptance criteria | Written before backtest — prevents post-hoc rationalisation |
| Parameter freeze during PT-01 | Changing a live system mid-test makes results uninterpretable |
| Branch A / Branch B separation | Production frozen; research continues in isolation |
| Seven-gate circuit breaker | No order reaches the broker unless all seven conditions clear |
| Hash-chained audit records | Tamper-evident run history; each record links to its predecessor |
| §18 amendment protocol | Any criteria change after initial lock requires written justification |
| Regime gating | L-model restricted to BULL_TRENDING — BULL_VOLATILE L-trades ran at −0.088R avg (n=70), gating removed ~6R of drag |
| 2×ATR stop, 2R target | Symmetric risk/reward; stop distance calibrated to signal-specific stop-out analysis |

---

## What Is Public

| Component | Published |
|---|---|
| Architecture diagrams | ✅ |
| Database schema | ✅ |
| PT-01 validation protocol | ✅ |
| Acceptance criteria (all 17 sections, ~40 criteria) | ✅ |
| Parameter governance & decision log | ✅ |
| Audit framework design | ✅ |
| Regime classification overview | ✅ |
| Circuit breaker interface | ✅ (interface only) |
| Testing philosophy & examples | ✅ |
| CI/CD pipeline | ✅ |
| Incident log | ✅ |
| Signal engine logic | ❌ |
| Broker integration | ❌ |
| Execution pipeline | ❌ |
| Model parameters | ❌ |
| Watchlist | ❌ |

---

## Validation Protocol (PT-01)

The system does not go live on real capital until it passes a formal 90-day paper trading protocol. See [`docs/pt01-validation-protocol.md`](docs/pt01-validation-protocol.md) for the full specification.

**Three hypotheses under test:**

| Hypothesis | Test | Threshold |
|---|---|---|
| H1 · Trading | Forward expectancy ≥ backtest within tolerance | Within ±0.30R of 0.232R backtest benchmark |
| H2 · Execution | Bracket orders reach broker and fill correctly | ≥1 confirmed fill; zero unintended rejections |
| H3 · Operational | Scheduled pipeline runs reliably | ≥90% uptime over 90 trading days |

---

## Database Schema

Seven tables. All timestamps in ISO-8601 UTC. No ORM — raw SQL through typed repository functions.

See [`docs/database-schema.md`](docs/database-schema.md) and [`examples/schema.sql`](examples/schema.sql).

---

## Governance

Every parameter change, scope decision, and methodology amendment is recorded in a decision log with rationale. Acceptance criteria are version-controlled and locked — a formal amendment process (§18) governs any post-lock changes.

See [`docs/governance.md`](docs/governance.md).

---

## Acceptance Criteria

40+ pre-committed quantitative thresholds across 17 sections: statistical validity, return metrics, risk metrics, gap risk, alpha, temporal stability, transaction cost sensitivity, regime stability, model-level requirements, robustness under perturbation, paper trading gates, and the authorization decision framework.

Pre-committed means written before the backtest was run. The §18 amendment log records every change, with the original value preserved.

See [`ACCEPTANCE_CRITERIA.md`](ACCEPTANCE_CRITERIA.md).

---

## Repository Structure (Private)

```
TradingFilter/
├── src/
│   ├── broker/              # Alpaca integration [private]
│   ├── auto_execute.py      # Circuit breaker engine [private]
│   ├── signal_engine/       # Model logic [private]
│   ├── regime.py            # Regime classifier [private]
│   ├── db.py                # Schema init + migrations
│   ├── repositories/        # Typed DB access layer
│   ├── api.py               # FastAPI operator dashboard backend
│   └── integrity/           # Calendar, data validation
├── config/                  # Parameters & watchlist [private]
├── tests/                   # ~200 unit + integration tests
├── docs/                    # Governance, criteria, logs
├── dashboard_web.html        # Operator dashboard (single-file DC app)
└── run_daily.py             # Pipeline entry point [private]
```

---

## Background

This project grew from academic work in quantitative finance (MScFE). The research question driving PT-01: does a rule-based signal filtering system, with institutional-grade governance, produce forward expectancy that is statistically consistent with its backtest? The engineering challenge is building the infrastructure that can answer that question honestly.

---

## Contact

Douglas Owiye · [owiyedouglas@gmail.com](mailto:owiyedouglas@gmail.com)

# Phase 2: Multi-asset investments & net worth (outline)

Refine into full stories (with acceptance checklists) when Phase 1 is done. Manual entry first, no auto-sync; daily prices/NAV only (D-08).

- **P2-01** Investment data model: `instruments`, `holdings`, `holding_transactions`, `prices` + RLS
- **P2-02** Stocks: manual buy/sell, average cost, current value
- **P2-03** Mutual funds: manual buy/sell/SIP entries, NAV-based value
- **P2-04** Fixed deposits: principal, rate, tenure, maturity value
- **P2-05** Recurring deposits: instalments, maturity value
- **P2-06** Bonds and generic gold (quantity x price)
- **P2-07** Daily price/NAV fetch job (GitHub Actions cron to FastAPI; `yfinance` / `mftool`)
- **P2-08** Net worth: accounts + holdings, with history over time
- **P2-09** Investments dashboard: allocation, gains, maturity calendar
- **P2-10** CSV import for broker holdings/transactions

**Open:** price data source reliability; FD/RD interest calculation conventions.

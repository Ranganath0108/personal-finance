# Phase 4: AI financial assistant (outline)

Refine when Phase 3 is done. Anonymise first, opt-in, suggest-and-approve (D-09).

- **P4-01** Consent screen and `ai_consents`; AI features off until opted in
- **P4-02** Anonymiser: category totals, amounts, dates, generic merchants; strip account numbers, names, UPI IDs, phones (with tests)
- **P4-03** LLM client with provider abstraction, rate-limit handling and caching (free-tier limits)
- **P4-04** Monthly cashflow insights and overspending flags
- **P4-05** Budget recommendations saved as `ai_suggestions`; user approves or rejects, and approval applies the change
- **P4-06** Natural-language Q&A about financial health, answered from anonymised aggregates
- **P4-07** Audit trail: what was sent to the LLM and what was suggested

**Open:** provider choice and no-training terms; how to answer questions needing per-transaction detail without leaking it.

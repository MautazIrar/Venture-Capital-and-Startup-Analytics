# Data dictionary and measurement rules

## Tables and grain

| Table | Grain | Primary key | Foreign keys | Key analytical fields |
|---|---|---|---|---|
| company | One company | id | — | name, category_code, status, founded_at, closed_at, country_code, funding_total |
| fund | One fund | id | — | name, founded_at, country_code, investment_rounds, invested_companies |
| funding_round | One funding event | id | company_id → company | funded_at, funding_round_type, raised_amount, pre_money_valuation, participants, is_first_round, is_last_round |
| investment | One fund participation record in a round | id | funding_round_id → funding_round; company_id → company; fund_id → fund | No amount field; count activity, not allocated dollars |
| acquisition | One acquisition transaction | id | acquiring_company_id and acquired_company_id → company | term_code, price_amount, acquired_at |
| people | One person record associated with a company | id | company_id → company | first_name, last_name |
| education | One education record | id | person_id → people | degree_type, institution, graduated_at |

Full column definitions appear in [schema.sql](schema.sql). Domain and social fields are nullable and unused in the synthetic dataset. Degree type is text because the provided ERD contains no degree lookup. Dates are ISO formatted; flags use 0/1. Demo currency is assumed USD and stored as integer dollars; a real source would require currency normalization and confirmed units. The generator uses deterministic fictional records and a December 31, 2024 snapshot.

## Measures

- **Disclosed funding:** SUM(raised_amount) across funding_round records, excluding NULL. A NULL amount means undisclosed, not zero. Include known round count alongside the sum.
- **Fund portfolio size:** COUNT(DISTINCT investment.company_id), grouped by fund. No fund-level committed-dollar claims are possible.
- **Closed status share:** count of closed companies divided by observed total companies in scope. Not a failure probability or survival rate.
- **Acquisition deal value:** SUM(price_amount) for deals with known amounts; report deal count and disclosed count. No investor return or acquisition premium is implied.
- **Education coverage:** persons with one or more education records divided by persons in scope. Multiple degrees do not multiply person counts. No role field proves who is a founder.
- **Stage overlap:** companies that have both seed and Series A records divided by companies with seed records. Not time-adjusted cohort conversion, and not a causal prediction.
- **Company funding_total:** in this demo, equals sum of rounds if every amount is known; zero if no rounds; NULL when any amount is missing. Real source definition may differ.
- **Company investment_rounds:** set to zero in the fictional sample because no outbound company-investment relationship is modeled; not used for analytics.
- **Date:** round-year metrics use funded_at, not company founded_at or investment created_at. Annual groups cover only years present in the data.

## Limitations

Original data and completed TripleTen SQL queries were not supplied. Data types, units, optionality, source status vocabulary and currency treatment are assumptions. The schema is reconstructed from the supplied diagram and adapted for SQLite. Demo checks enforce generator-specific conventions; actual data may require a different policy rather than being treated as invalid. Source data with investment duplicates or missing keys should be investigated, not automatically deleted. Sample values have no real market significance.

# Venture Capital & Startup Analytics | SQL

![SQL](https://img.shields.io/badge/SQL-336791?style=flat-square) ![SQLite](https://img.shields.io/badge/SQLite-003B57?style=flat-square&logo=sqlite&logoColor=white)

**Primary analytics tool:** SQL (SQLite; AI-assisted practice project using synthetic data)

A portfolio SQL case study based on a seven-table relational database schema from the TripleTen Business Intelligence Analytics coursework. The business objective is to demonstrate how an analyst can compare fundraising trends, sector participation, fund portfolios, startup status and acquisitions using relational data.

**Data disclosure:** All database records and results in this repository are synthetic, reproducible examples. The supplied source was an entity-relationship diagram, not the original data or SQL submission. The SQL and sample dataset were developed as a new portfolio practice project with AI assistance. Nothing in the demo represents an actual venture investment, company or market trend.

## Business questions

1. How much disclosed funding is recorded by year, sector, country and round stage?
2. Which funds have the largest distinct company portfolios?
3. How are company statuses distributed by sector?
4. Which acquisition categories and deals show the highest disclosed transaction values?
5. How many company-associated people have recorded education?
6. What share of seed-funded companies also have an observed Series A?
7. How can joins between funding rounds and investment records be validated before reporting?

## Example results (fictional data)

| KPI | Synthetic sample |
|---|---:|
| Companies | 120 |
| Funds | 24 |
| Funding rounds | 237 |
| Investment records | 617 |
| Acquisitions | 18 |
| Disclosed round amounts | 224 of 237 |
| Disclosed round funding | $1.567 billion |
| People / education records | 304 / 280 |

![Synthetic funding analysis](Demo_Funding_Overview.png)

The fictional fintech sector ranks first for disclosed funding ($366.5M), with software next ($356.7M). The fictional Demo Fund 14 has the largest distinct portfolio (33 companies). The 2021 sample records the highest annual disclosed funding ($441.7M). These results show the query workflow, not conclusions about the real VC industry. The generated sample raises larger amounts in later modeled stages, so timing and sector patterns are properties of the generator.

## Database relationships

```mermaid
erDiagram
    COMPANY ||--o{ FUNDING_ROUND : receives
    COMPANY ||--o{ INVESTMENT : receives
    FUNDING_ROUND ||--o{ INVESTMENT : includes
    FUND o|--o{ INVESTMENT : participates
    COMPANY ||--o{ ACQUISITION : buyer
    COMPANY ||--o{ ACQUISITION : target
    COMPANY o|--o{ PEOPLE : associated_with
    PEOPLE ||--o{ EDUCATION : has
```

See [data dictionary and measurement rules](DATA_DICTIONARY.md) for field choices, granularity and limitations. The original ERD marks degree_type as a foreign key without a referenced table; the demo stores it as text.

## SQL analysis

| Query | Technique | Output |
|---|---|---|
| 01 Overview | Scalar subqueries and counts | [CSV](01_overview.csv) |
| 02 Yearly funding | Date grouping, aggregates | [CSV](02_annual_funding.csv) |
| 03 Sector rankings | CTEs, joins, DENSE_RANK | [CSV](03_sector_rankings.csv) |
| 04 Country activity | LEFT JOIN, COUNT DISTINCT | [CSV](04_country_activity.csv) |
| 05 Funding stage | AVG, MIN, MAX, SUM | [CSV](05_funding_stage.csv) |
| 06 Fund portfolios | CTE, distinct counts, window function | [CSV](06_fund_portfolios.csv) |
| 07 Company status | Conditional aggregation and percentages | [CSV](07_company_status_by_sector.csv) |
| 08 Acquisitions | Two aliases of company | [CSV](08_acquisition_activity.csv) |
| 09 Largest disclosed deals | Ranking window and LIMIT | [CSV](09_top_deals.csv) |
| 10 Education coverage | Pre-aggregation and LEFT JOIN | [CSV](10_education_coverage.csv) |
| 11 Stage overlap | Conditional aggregation, CTE | [CSV](11_round_progression.csv) |
| 12 Top-funded companies | CTE and DENSE_RANK | [CSV](12_top_funded_companies.csv) |

Full queries: [analysis.sql](analysis.sql).

## Validation and reproducibility

The data model preserves each funding round once. Fund involvement is not the amount invested by that fund, because investment has no monetary amount. Summing funding_round.raised_amount after a many-investor join double counts the same round. The project validates joins, participant counts, first/last flags, company and fund totals, chronological eligibility and acquisition statuses. All ten quality checks and six automated tests passed on the delivered sample. See [quality results](quality_checks.csv), [validation queries](quality_checks.sql), and [automated tests](test_analysis.py).

## Run locally

The included venture_demo.sqlite database can be opened in **DB Browser for SQLite** or any SQLite client supporting common table expressions and window functions (SQLite 3.25+). Open the Execute SQL tab, paste individual queries from analysis.sql, and run them.

Alternatively, with Python 3 installed, run:

```bash
python run_analysis.py
python test_analysis.py
```

To regenerate a separate database:

```bash
python generate_demo.py --output fresh_demo.sqlite
python run_analysis.py --database fresh_demo.sqlite --out fresh_results
```

The generator refuses to overwrite an existing file. The core database, queries and tests need only Python's standard library. Optional chart recreation: install matplotlib, then run python create_charts.py.

The SQLite schema and queries are intentionally mostly standard SQL, but specific types, functions and quoting may need adjustment in PostgreSQL. The project is tested in SQLite only. To use actual coursework data, obtain the authorized original tables, inspect column types and flags, adapt the loader, validate all keys, replace the synthetic exports and recheck every conclusion.

## Skills demonstrated

Relational modeling; primary and foreign keys; SQL joins; aggregate functions; CTEs; conditional expressions; window functions; NULL handling; grain-aware KPI design; validation; reproducible reporting. Review and practice the SQL before presenting this project to interviewers.

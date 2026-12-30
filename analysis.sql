-- name: 01_overview
-- Company-level funding totals and round-level amounts are kept separate.
SELECT (SELECT COUNT(*) FROM company) AS companies,
       (SELECT COUNT(*) FROM fund) AS funds,
       (SELECT COUNT(*) FROM funding_round) AS funding_rounds,
       (SELECT COUNT(*) FROM funding_round WHERE raised_amount IS NOT NULL) AS disclosed_rounds,
       (SELECT SUM(raised_amount) FROM funding_round) AS disclosed_funding_usd,
       (SELECT COUNT(*) FROM investment) AS investment_records,
       (SELECT COUNT(*) FROM acquisition) AS acquisitions,
       (SELECT COUNT(*) FROM acquisition WHERE price_amount IS NOT NULL) AS disclosed_acquisitions,
       (SELECT COUNT(*) FROM people) AS people,
       (SELECT COUNT(*) FROM education) AS education_records;

-- name: 02_annual_funding
-- Known round amounts only; missing amounts remain missing, not zero.
SELECT SUBSTR(CAST(funded_at AS TEXT),1,4) AS funding_year,
       COUNT(*) AS rounds, COUNT(DISTINCT company_id) AS funded_companies,
       COUNT(raised_amount) AS disclosed_rounds,
       SUM(raised_amount) AS disclosed_funding_usd,
       ROUND(AVG(raised_amount),2) AS avg_disclosed_round_usd
FROM funding_round WHERE funded_at IS NOT NULL GROUP BY 1 ORDER BY 1;

-- name: 03_sector_rankings
-- Aggregate rounds first to preserve one row per company.
WITH company_funding AS (
    SELECT company_id, COUNT(*) AS rounds, COUNT(raised_amount) AS disclosed_rounds,
           SUM(raised_amount) AS funding_usd
    FROM funding_round GROUP BY company_id
), sector AS (
    SELECT COALESCE(c.category_code,'unknown') AS sector, COUNT(*) AS companies,
           COUNT(cf.company_id) AS funded_companies, SUM(COALESCE(cf.rounds,0)) AS rounds,
           SUM(COALESCE(cf.disclosed_rounds,0)) AS disclosed_rounds, SUM(cf.funding_usd) AS disclosed_funding_usd
    FROM company c LEFT JOIN company_funding cf ON c.id=cf.company_id GROUP BY 1
)
SELECT *, DENSE_RANK() OVER (ORDER BY CASE WHEN disclosed_funding_usd IS NULL THEN 1 ELSE 0 END, disclosed_funding_usd DESC) AS sector_rank
FROM sector ORDER BY sector_rank, sector;

-- name: 04_country_activity
SELECT COALESCE(c.country_code,'unknown') AS country, COUNT(DISTINCT c.id) AS companies,
       COUNT(DISTINCT r.company_id) AS funded_companies,
       COUNT(r.id) AS rounds, COUNT(r.raised_amount) AS disclosed_rounds,
       SUM(r.raised_amount) AS disclosed_funding_usd
FROM company c LEFT JOIN funding_round r ON c.id=r.company_id
GROUP BY 1 ORDER BY CASE WHEN SUM(r.raised_amount) IS NULL THEN 1 ELSE 0 END,SUM(r.raised_amount) DESC,1;

-- name: 05_funding_stage
SELECT COALESCE(funding_round_type,'unknown') AS stage, COUNT(*) AS rounds,
       COUNT(raised_amount) AS disclosed_rounds, SUM(raised_amount) AS disclosed_funding_usd,
       ROUND(AVG(raised_amount),2) AS avg_disclosed_round_usd,
       MIN(raised_amount) AS min_disclosed_usd, MAX(raised_amount) AS max_disclosed_usd
FROM funding_round GROUP BY 1 ORDER BY rounds DESC,stage;

-- name: 06_fund_portfolios
-- Round amounts cannot be allocated to individual funds: investment has no check amount.
WITH activity AS (
 SELECT fund_id, COUNT(*) AS investments,COUNT(DISTINCT funding_round_id) AS distinct_rounds,
        COUNT(DISTINCT company_id) AS portfolio_companies
 FROM investment WHERE fund_id IS NOT NULL GROUP BY fund_id
)
SELECT f.name AS fund, COALESCE(a.investments,0) AS investment_records,
       COALESCE(a.distinct_rounds,0) AS distinct_rounds,
       COALESCE(a.portfolio_companies,0) AS portfolio_companies,
       DENSE_RANK() OVER (ORDER BY COALESCE(a.portfolio_companies,0) DESC) AS portfolio_rank
FROM fund f LEFT JOIN activity a ON f.id=a.fund_id
ORDER BY portfolio_rank,fund;

-- name: 07_company_status_by_sector
-- Snapshot status share, not a probability of future startup failure.
SELECT COALESCE(category_code,'unknown') AS sector, COUNT(*) AS companies,
       SUM(CASE WHEN status='operating' THEN 1 ELSE 0 END) AS operating,
       SUM(CASE WHEN status='closed' THEN 1 ELSE 0 END) AS closed,
       SUM(CASE WHEN status='acquired' THEN 1 ELSE 0 END) AS acquired,
       ROUND(100.0*SUM(CASE WHEN status='closed' THEN 1 ELSE 0 END)/NULLIF(COUNT(*),0),2) AS closed_share_pct
FROM company GROUP BY 1 ORDER BY companies DESC,sector;

-- name: 08_acquisition_activity
-- Two distinct roles for the company table; unknown price excluded from average.
SELECT COALESCE(target.category_code,'unknown') AS acquired_sector,
       COUNT(a.id) AS deals,COUNT(a.price_amount) AS disclosed_deals,
       SUM(a.price_amount) AS disclosed_deal_value_usd,ROUND(AVG(a.price_amount),2) AS avg_disclosed_deal_usd,
       COUNT(DISTINCT buyer.id) AS unique_acquirers
FROM acquisition a JOIN company target ON a.acquired_company_id=target.id
JOIN company buyer ON a.acquiring_company_id=buyer.id
GROUP BY 1 ORDER BY deals DESC,acquired_sector;

-- name: 09_top_deals
SELECT a.acquired_at,buyer.name AS buyer,target.name AS target,a.term_code,a.price_amount,
       DENSE_RANK() OVER (ORDER BY a.price_amount DESC) AS price_rank
FROM acquisition a JOIN company buyer ON buyer.id=a.acquiring_company_id
JOIN company target ON target.id=a.acquired_company_id
WHERE a.price_amount IS NOT NULL ORDER BY price_rank,a.id LIMIT 10;

-- name: 10_education_coverage
-- People are company-associated records; the schema cannot identify founders.
WITH person_degree AS (
 SELECT person_id,COUNT(*) AS education_count FROM education GROUP BY person_id
)
SELECT COALESCE(c.category_code,'unknown') AS sector,COUNT(p.id) AS people,
       SUM(CASE WHEN d.person_id IS NOT NULL THEN 1 ELSE 0 END) AS people_with_education,
       ROUND(100.0*SUM(CASE WHEN d.person_id IS NOT NULL THEN 1 ELSE 0 END)/NULLIF(COUNT(p.id),0),2) AS education_coverage_pct
FROM people p LEFT JOIN person_degree d ON p.id=d.person_id
LEFT JOIN company c ON p.company_id=c.id GROUP BY 1 ORDER BY people DESC,sector;

-- name: 11_round_progression
-- Observed progression from seed to Series A per company, not cohort-adjusted conversion.
WITH company_stage AS (
 SELECT company_id,MAX(CASE WHEN funding_round_type='seed' THEN 1 ELSE 0 END) AS seed,
 MAX(CASE WHEN funding_round_type='series_a' THEN 1 ELSE 0 END) AS series_a,
 MAX(CASE WHEN funding_round_type='series_b' THEN 1 ELSE 0 END) AS series_b
 FROM funding_round GROUP BY company_id
)
SELECT SUM(seed) AS seed_companies,
       SUM(CASE WHEN seed=1 AND series_a=1 THEN 1 ELSE 0 END) AS seed_and_a,
       ROUND(100.0*SUM(CASE WHEN seed=1 AND series_a=1 THEN 1 ELSE 0 END)/NULLIF(SUM(seed),0),2) AS seed_a_overlap_pct,
       SUM(CASE WHEN series_a=1 AND series_b=1 THEN 1 ELSE 0 END) AS a_and_b
FROM company_stage;

-- name: 12_top_funded_companies
WITH totals AS (
 SELECT company_id,COUNT(*) AS rounds, COUNT(raised_amount) AS disclosed_rounds,
        SUM(raised_amount) AS disclosed_funding_usd
 FROM funding_round GROUP BY company_id
)
SELECT c.name,c.category_code,c.country_code,c.status,t.rounds,t.disclosed_rounds,t.disclosed_funding_usd,
       DENSE_RANK() OVER (ORDER BY t.disclosed_funding_usd DESC) AS funding_rank
FROM totals t JOIN company c ON c.id=t.company_id
WHERE t.disclosed_funding_usd IS NOT NULL ORDER BY funding_rank,c.id LIMIT 10;

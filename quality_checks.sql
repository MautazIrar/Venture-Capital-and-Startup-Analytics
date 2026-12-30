-- name: 01_investment_company_mismatch
SELECT COUNT(*) AS violations FROM investment i JOIN funding_round r ON i.funding_round_id=r.id WHERE i.company_id<>r.company_id;
-- name: 02_duplicate_fund_round
SELECT COUNT(*) AS violations FROM (
SELECT funding_round_id,fund_id FROM investment WHERE fund_id IS NOT NULL GROUP BY 1,2 HAVING COUNT(*)>1
) duplicates;
-- name: 03_round_participants
SELECT COUNT(*) AS violations FROM (
SELECT r.id FROM funding_round r LEFT JOIN investment i ON r.id=i.funding_round_id
GROUP BY r.id,r.participants HAVING COUNT(i.id)<>r.participants
) mismatches;
-- name: 04_round_flags
SELECT COUNT(*) AS violations FROM (
SELECT company_id FROM funding_round GROUP BY company_id HAVING SUM(is_first_round)<>1 OR SUM(is_last_round)<>1
) mismatches;
-- name: 05_company_funding_total
WITH totals AS (
 SELECT company_id, COUNT(*) AS n, COUNT(raised_amount) AS disclosed, SUM(raised_amount) AS total
 FROM funding_round GROUP BY company_id
)
SELECT COUNT(*) AS violations FROM company c LEFT JOIN totals t ON c.id=t.company_id
WHERE c.funding_rounds<>COALESCE(t.n,0)
OR (COALESCE(t.n,0)=0 AND (c.funding_total IS NULL OR c.funding_total<>0))
OR (t.n=t.disclosed AND (c.funding_total IS NULL OR c.funding_total<>t.total))
OR (t.n>t.disclosed AND c.funding_total IS NOT NULL);
-- name: 06_fund_totals
WITH totals AS (SELECT fund_id,COUNT(DISTINCT funding_round_id) AS rounds,COUNT(DISTINCT company_id) AS companies
FROM investment GROUP BY fund_id)
SELECT COUNT(*) AS violations FROM fund f LEFT JOIN totals t ON f.id=t.fund_id
WHERE f.investment_rounds<>COALESCE(t.rounds,0) OR f.invested_companies<>COALESCE(t.companies,0);
-- name: 07_funding_before_founding
SELECT COUNT(*) AS violations FROM funding_round r JOIN company c ON r.company_id=c.id WHERE r.funded_at<c.founded_at;
-- name: 08_acquisition_status
SELECT COUNT(*) AS violations FROM company c WHERE (c.status='acquired' AND NOT EXISTS (SELECT 1 FROM acquisition a WHERE a.acquired_company_id=c.id))
OR (c.status<>'acquired' AND EXISTS (SELECT 1 FROM acquisition a WHERE a.acquired_company_id=c.id));
-- name: 09_funding_after_exit
SELECT COUNT(*) AS violations FROM funding_round r JOIN company c ON c.id=r.company_id
WHERE (c.closed_at IS NOT NULL AND r.funded_at>c.closed_at)
OR EXISTS (SELECT 1 FROM acquisition a WHERE a.acquired_company_id=c.id AND r.funded_at>a.acquired_at);

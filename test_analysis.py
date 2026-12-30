"""Independent reconciliation and negative-case tests for the fictional database."""
import sqlite3
import unittest
from generate_demo import build
from run_analysis import named_queries, BASE

class AnalyticsTests(unittest.TestCase):
    def setUp(self):
        self.c=sqlite3.connect(":memory:")
        build(self.c)
        self.queries=dict(named_queries(BASE/"analysis.sql"))
        self.checks=dict(named_queries(BASE/"quality_checks.sql"))
    def tearDown(self): self.c.close()
    def test_all_queries_run(self):
        for name,sql in self.queries.items():
            with self.subTest(name=name): self.assertTrue(self.c.execute(sql).fetchall())
    def test_clean_data(self):
        self.assertEqual(self.c.execute("PRAGMA foreign_key_check").fetchall(),[])
        for name,sql in self.checks.items():
            with self.subTest(name=name):self.assertEqual(self.c.execute(sql).fetchone()[0],0)
    def test_known_total_and_no_double_counting(self):
        expected=sum(r[0] for r in self.c.execute("SELECT raised_amount FROM funding_round WHERE raised_amount IS NOT NULL"))
        self.assertEqual(expected,1567000000)
        for name,col in [("02_annual_funding",4),("03_sector_rankings",5),("04_country_activity",5),("05_funding_stage",3)]:
            rows=self.c.execute(self.queries[name]).fetchall()
            self.assertEqual(sum(x[col] or 0 for x in rows),expected)
        joined=self.c.execute("SELECT SUM(r.raised_amount) FROM funding_round r JOIN investment i ON i.funding_round_id=r.id").fetchone()[0]
        self.assertGreater(joined,expected)
    def test_mismatched_investment_is_detected(self):
        self.c.execute("UPDATE investment SET company_id=CASE WHEN company_id=1 THEN 2 ELSE 1 END WHERE id=1")
        self.assertEqual(self.c.execute(self.checks["01_investment_company_mismatch"]).fetchone()[0],1)
    def test_duplicate_investment_is_detected(self):
        self.c.execute("INSERT INTO investment SELECT 999999,funding_round_id,company_id,fund_id,created_at,updated_at FROM investment WHERE id=1")
        self.assertEqual(self.c.execute(self.checks["02_duplicate_fund_round"]).fetchone()[0],1)
    def test_unknown_funding_not_zero(self):
        self.assertEqual(self.c.execute("SELECT COUNT(*) FROM funding_round WHERE raised_amount IS NULL").fetchone()[0],13)
        self.assertEqual(self.c.execute("SELECT COUNT(*) FROM company WHERE funding_rounds=0 AND funding_total=0").fetchone()[0],10)
        self.assertGreater(self.c.execute("SELECT COUNT(*) FROM company WHERE funding_total IS NULL").fetchone()[0],0)
if __name__=="__main__":unittest.main(verbosity=2)

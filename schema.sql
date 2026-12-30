-- Schema adapted from the supplied TripleTen ERD.
-- SQLite 3.25+; integer USD demo amounts; DATE and TIMESTAMP stored as ISO text in SQLite.
CREATE TABLE company (
 id INTEGER PRIMARY KEY, name TEXT NOT NULL, category_code TEXT, status TEXT,
 founded_at DATE, closed_at DATE, domain TEXT, twitter_username TEXT, country_code TEXT,
 investment_rounds INTEGER CHECK(investment_rounds >= 0), funding_rounds INTEGER CHECK(funding_rounds >= 0),
 funding_total BIGINT CHECK(funding_total >= 0), milestones INTEGER CHECK(milestones >= 0),
 created_at TIMESTAMP, updated_at TIMESTAMP
);
CREATE TABLE fund (
 id INTEGER PRIMARY KEY, name TEXT NOT NULL, founded_at DATE, domain TEXT, twitter_username TEXT,
 country_code TEXT, investment_rounds INTEGER CHECK(investment_rounds >= 0),
 invested_companies INTEGER CHECK(invested_companies >= 0), milestones INTEGER CHECK(milestones >= 0),
 created_at TIMESTAMP, updated_at TIMESTAMP
);
CREATE TABLE funding_round (
 id INTEGER PRIMARY KEY, company_id INTEGER NOT NULL REFERENCES company(id),
 funded_at DATE, funding_round_type TEXT, raised_amount BIGINT CHECK(raised_amount >= 0),
 pre_money_valuation BIGINT CHECK(pre_money_valuation >= 0), participants INTEGER CHECK(participants >= 0),
 is_first_round INTEGER CHECK(is_first_round IN (0,1)),
 is_last_round INTEGER CHECK(is_last_round IN (0,1)),
 created_at TIMESTAMP, updated_at TIMESTAMP
);
CREATE TABLE investment (
 id INTEGER PRIMARY KEY, funding_round_id INTEGER NOT NULL REFERENCES funding_round(id),
 company_id INTEGER NOT NULL REFERENCES company(id), fund_id INTEGER REFERENCES fund(id),
 created_at TIMESTAMP, updated_at TIMESTAMP
);
CREATE TABLE acquisition (
 id INTEGER PRIMARY KEY, acquiring_company_id INTEGER NOT NULL REFERENCES company(id),
 acquired_company_id INTEGER NOT NULL REFERENCES company(id),
 term_code TEXT, price_amount BIGINT CHECK(price_amount >= 0), acquired_at DATE,
 created_at TIMESTAMP, updated_at TIMESTAMP,
 CHECK(acquiring_company_id <> acquired_company_id)
);
CREATE TABLE people (
 id INTEGER PRIMARY KEY, first_name TEXT, last_name TEXT, company_id INTEGER REFERENCES company(id),
 twitter_username TEXT, created_at TIMESTAMP, updated_at TIMESTAMP
);
CREATE TABLE education (
 id INTEGER PRIMARY KEY, person_id INTEGER NOT NULL REFERENCES people(id),
 degree_type TEXT, institution TEXT, graduated_at DATE, created_at TIMESTAMP, updated_at TIMESTAMP
);
-- The ERD labels degree_type as FK but supplies no target table, so it is descriptive text.
CREATE INDEX idx_round_company_date ON funding_round(company_id, funded_at);
CREATE INDEX idx_investment_round ON investment(funding_round_id);
CREATE INDEX idx_investment_fund ON investment(fund_id);
CREATE INDEX idx_acquisition_target ON acquisition(acquired_company_id);
CREATE INDEX idx_people_company ON people(company_id);
CREATE INDEX idx_education_person ON education(person_id);

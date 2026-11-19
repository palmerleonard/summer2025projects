-- File: discounted_cash_flow_analysis.sql
-- Purpose: Build a 5-year discounted cash flow (DCF) valuation from project-level
-- financial data, including free cash flow, terminal value, and enterprise value.
-- Dialect: SQLite (also uses broadly portable SQL syntax).
-- All figures are illustrative, not actual company financial statements.

DROP VIEW IF EXISTS v_dcf_valuation;
DROP VIEW IF EXISTS v_discounted_cash_flows;
DROP VIEW IF EXISTS v_project_free_cash_flow;
DROP TABLE IF EXISTS dcf_assumptions;
DROP TABLE IF EXISTS project_financials;

CREATE TABLE project_financials (
    project_id INTEGER NOT NULL,
    project_name TEXT NOT NULL,
    forecast_year INTEGER NOT NULL,
    revenue REAL NOT NULL,
    operating_cost REAL NOT NULL,
    depreciation REAL NOT NULL,
    capital_expenditure REAL NOT NULL,
    change_in_net_working_capital REAL NOT NULL,
    PRIMARY KEY (project_id, forecast_year)
);

CREATE TABLE dcf_assumptions (
    project_id INTEGER PRIMARY KEY,
    discount_rate REAL NOT NULL CHECK (discount_rate > 0),
    tax_rate REAL NOT NULL CHECK (tax_rate BETWEEN 0 AND 1),
    terminal_growth_rate REAL NOT NULL,
    CHECK (discount_rate > terminal_growth_rate)
);

-- Two projects with different cost structures and valuation assumptions.
INSERT INTO dcf_assumptions VALUES
(1, 0.10, 0.25, 0.025),
(2, 0.12, 0.25, 0.020);

INSERT INTO project_financials VALUES
(1, 'Automation Platform', 1, 1200000, 720000, 80000, 120000, 30000),
(1, 'Automation Platform', 2, 1350000, 790000, 85000, 125000, 35000),
(1, 'Automation Platform', 3, 1530000, 870000, 90000, 130000, 40000),
(1, 'Automation Platform', 4, 1720000, 960000, 95000, 135000, 45000),
(1, 'Automation Platform', 5, 1930000, 1050000, 100000, 140000, 50000),
(2, 'Consulting Expansion', 1, 950000, 680000, 40000, 65000, 25000),
(2, 'Consulting Expansion', 2, 1040000, 730000, 42000, 68000, 28000),
(2, 'Consulting Expansion', 3, 1140000, 780000, 44000, 72000, 30000),
(2, 'Consulting Expansion', 4, 1250000, 840000, 46000, 76000, 32000),
(2, 'Consulting Expansion', 5, 1370000, 900000, 48000, 80000, 35000);

-- BEFORE: inspect raw projected revenue, costs, and investments.
-- SELECT * FROM project_financials ORDER BY project_id, forecast_year;

-- CHANGE #1: Calculate EBIT, taxes on EBIT (with zero tax benefit for losses),
-- NOPAT, and unlevered free cash flow (FCFF).
-- FCFF = EBIT - taxes on EBIT + depreciation - capex - change in NWC.
CREATE VIEW v_project_free_cash_flow AS
WITH operating AS (
    SELECT f.*, a.discount_rate, a.tax_rate, a.terminal_growth_rate,
           f.revenue - f.operating_cost - f.depreciation AS ebit
    FROM project_financials f
    JOIN dcf_assumptions a ON a.project_id = f.project_id
)
SELECT *,
       ROUND(CASE WHEN ebit > 0 THEN ebit * tax_rate ELSE 0 END, 2) AS operating_taxes,
       ROUND(ebit - CASE WHEN ebit > 0 THEN ebit * tax_rate ELSE 0 END, 2) AS nopat,
       ROUND(ebit - CASE WHEN ebit > 0 THEN ebit * tax_rate ELSE 0 END
             + depreciation - capital_expenditure - change_in_net_working_capital, 2) AS free_cash_flow
FROM operating;

-- CHANGE #2: Discount each annual FCFF to present value.
CREATE VIEW v_discounted_cash_flows AS
SELECT project_id, project_name, forecast_year, free_cash_flow,
       discount_rate,
       ROUND(free_cash_flow / POWER(1.0 + discount_rate, forecast_year), 2) AS pv_free_cash_flow
FROM v_project_free_cash_flow;

-- CHANGE #3: Add Gordon growth terminal value, discounted to today.
-- Terminal value at year 5 = FCFF_5 * (1 + g) / (WACC - g).
-- Enterprise value = PV of years 1-5 FCFF + PV of terminal value.
CREATE VIEW v_dcf_valuation AS
WITH cash_flow_totals AS (
    SELECT project_id, MAX(project_name) AS project_name,
           ROUND(SUM(pv_free_cash_flow), 2) AS pv_forecast_cash_flows,
           MAX(forecast_year) AS terminal_year
    FROM v_discounted_cash_flows
    GROUP BY project_id
), terminal AS (
    SELECT f.project_id, f.free_cash_flow, f.discount_rate,
           f.terminal_growth_rate, t.terminal_year,
           f.free_cash_flow * (1.0 + f.terminal_growth_rate) /
               (f.discount_rate - f.terminal_growth_rate) AS terminal_value
    FROM v_project_free_cash_flow f
    JOIN cash_flow_totals t ON t.project_id = f.project_id
    WHERE f.forecast_year = t.terminal_year
)
SELECT c.project_id, c.project_name, c.pv_forecast_cash_flows,
       ROUND(t.terminal_value, 2) AS terminal_value_at_year_5,
       ROUND(t.terminal_value / POWER(1.0 + t.discount_rate, t.terminal_year), 2) AS pv_terminal_value,
       ROUND(c.pv_forecast_cash_flows +
           t.terminal_value / POWER(1.0 + t.discount_rate, t.terminal_year), 2) AS enterprise_value
FROM cash_flow_totals c
JOIN terminal t ON t.project_id = c.project_id;

-- AFTER: inspect calculated annual FCFF and discounted FCFF.
SELECT project_id, project_name, forecast_year, free_cash_flow, pv_free_cash_flow
FROM v_discounted_cash_flows ORDER BY project_id, forecast_year;

-- FINAL: compare enterprise valuations across projects.
SELECT * FROM v_dcf_valuation ORDER BY enterprise_value DESC;

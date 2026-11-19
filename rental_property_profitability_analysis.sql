-- File: rental_property_profitability_analysis.sql
-- Purpose: Assess whether housing purchase prices are supported by rental income,
-- operating expenses, financing, and investor return requirements.
-- Dialect: SQLite. Fictional properties and illustrative assumptions only.
-- Run the entire script, then inspect the final SELECT results.

DROP VIEW IF EXISTS v_rental_rankings;
DROP VIEW IF EXISTS v_rental_valuation;
DROP VIEW IF EXISTS v_rental_cash_flow;
DROP TABLE IF EXISTS rental_assumptions;
DROP TABLE IF EXISTS housing_properties;

-- Housing prices and expected market rents are the starting dataset.
CREATE TABLE housing_properties (
    property_id INTEGER PRIMARY KEY,
    property_name TEXT NOT NULL,
    property_type TEXT NOT NULL,
    purchase_price REAL NOT NULL CHECK (purchase_price > 0),
    monthly_market_rent REAL NOT NULL CHECK (monthly_market_rent >= 0),
    annual_property_tax REAL NOT NULL,
    annual_insurance REAL NOT NULL,
    annual_hoa REAL NOT NULL,
    annual_maintenance REAL NOT NULL,
    annual_utilities REAL NOT NULL,
    annual_other_costs REAL NOT NULL
);

-- Different vacancy, management, capital reserve, and financing assumptions
-- produce different profitability outcomes for each house.
CREATE TABLE rental_assumptions (
    property_id INTEGER PRIMARY KEY,
    vacancy_rate REAL NOT NULL CHECK (vacancy_rate BETWEEN 0 AND 1),
    management_rate REAL NOT NULL CHECK (management_rate BETWEEN 0 AND 1),
    capital_reserve_rate REAL NOT NULL CHECK (capital_reserve_rate BETWEEN 0 AND 1),
    down_payment_rate REAL NOT NULL CHECK (down_payment_rate BETWEEN 0 AND 1),
    annual_interest_rate REAL NOT NULL CHECK (annual_interest_rate >= 0),
    loan_term_years INTEGER NOT NULL CHECK (loan_term_years > 0),
    closing_cost_rate REAL NOT NULL CHECK (closing_cost_rate >= 0),
    target_cap_rate REAL NOT NULL CHECK (target_cap_rate > 0),
    FOREIGN KEY (property_id) REFERENCES housing_properties(property_id)
);

INSERT INTO housing_properties VALUES
(101, 'Maple Street Cottage', 'Single Family', 180000, 1950, 1800, 1050, 0, 1200, 0, 350),
(102, 'Downtown Townhouse', 'Townhouse', 310000, 2200, 3600, 1450, 2400, 1800, 0, 500),
(103, 'Oak Avenue Duplex', 'Duplex', 265000, 3200, 3100, 1650, 0, 2400, 900, 650),
(104, 'Riverside Condo', 'Condo', 225000, 1650, 2500, 1100, 4200, 1000, 0, 300),
(105, 'Cedar Lane House', 'Single Family', 240000, 2450, 2200, 1200, 0, 1900, 0, 450),
(106, 'Hillcrest Fourplex', 'Fourplex', 540000, 5900, 6200, 3100, 0, 4800, 2200, 1000);

INSERT INTO rental_assumptions VALUES
(101, 0.04, 0.08, 0.05, 0.25, 0.065, 30, 0.03, 0.075),
(102, 0.07, 0.10, 0.06, 0.25, 0.072, 30, 0.03, 0.075),
(103, 0.05, 0.08, 0.06, 0.25, 0.065, 30, 0.03, 0.075),
(104, 0.08, 0.10, 0.06, 0.25, 0.070, 30, 0.03, 0.075),
(105, 0.05, 0.09, 0.05, 0.25, 0.067, 30, 0.03, 0.075),
(106, 0.06, 0.09, 0.07, 0.25, 0.068, 30, 0.03, 0.075);

-- BEFORE: raw housing purchase prices and rents.
SELECT property_id, property_name, purchase_price, monthly_market_rent
FROM housing_properties ORDER BY property_id;

-- CHANGE #1: Convert rent and expenses into net operating income (NOI).
-- Effective rental income = monthly rent * 12 * (1 - vacancy).
-- Management and capital reserves are percentages of effective rent.
-- For simplicity, capital reserves are deducted in this investor-focused
-- operating cash flow model; formal appraisal NOI may exclude capital reserves.
-- Mortgage payments are NOT deducted from NOI.
CREATE VIEW v_rental_cash_flow AS
WITH revenue AS (
    SELECT p.*, a.*,
           ROUND(p.monthly_market_rent * 12.0, 2) AS gross_scheduled_rent,
           ROUND(p.monthly_market_rent * 12.0 * (1.0 - a.vacancy_rate), 2) AS effective_rent
    FROM housing_properties p
    JOIN rental_assumptions a ON p.property_id = a.property_id
), expenses AS (
    SELECT *,
           ROUND(effective_rent * management_rate, 2) AS management_cost,
           ROUND(effective_rent * capital_reserve_rate, 2) AS capital_reserve,
           ROUND(annual_property_tax + annual_insurance + annual_hoa +
                 annual_maintenance + annual_utilities + annual_other_costs +
                 effective_rent * management_rate +
                 effective_rent * capital_reserve_rate, 2) AS annual_operating_costs
    FROM revenue
), operating AS (
    SELECT *, ROUND(effective_rent - annual_operating_costs, 2) AS annual_noi,
           ROUND(purchase_price * (1.0 - down_payment_rate), 2) AS loan_amount,
           ROUND(purchase_price * (down_payment_rate + closing_cost_rate), 2) AS initial_cash_invested
    FROM expenses
), debt AS (
    SELECT *,
           CASE WHEN annual_interest_rate = 0 THEN loan_amount / (12.0 * loan_term_years)
                ELSE loan_amount * (annual_interest_rate / 12.0) /
                     (1.0 - POWER(1.0 + annual_interest_rate / 12.0,
                                  -12.0 * loan_term_years))
           END AS monthly_mortgage_payment
    FROM operating
)
SELECT property_id, property_name, property_type, purchase_price,
       monthly_market_rent, gross_scheduled_rent, vacancy_rate, effective_rent,
       management_cost, capital_reserve, annual_operating_costs, annual_noi,
       loan_amount, initial_cash_invested,
       ROUND(monthly_mortgage_payment, 2) AS monthly_mortgage_payment,
       ROUND(monthly_mortgage_payment * 12.0, 2) AS annual_debt_service,
       ROUND(annual_noi - monthly_mortgage_payment * 12.0, 2) AS annual_cash_flow,
       ROUND((annual_noi - monthly_mortgage_payment * 12.0) / 12.0, 2) AS monthly_cash_flow,
       ROUND(100.0 * annual_noi / purchase_price, 2) AS cap_rate_pct,
       ROUND(100.0 * (annual_noi - monthly_mortgage_payment * 12.0) /
             NULLIF(initial_cash_invested, 0), 2) AS cash_on_cash_return_pct,
       ROUND(annual_noi / NULLIF(monthly_mortgage_payment * 12.0, 0), 2) AS debt_service_coverage,
       target_cap_rate
FROM debt;

-- CHANGE #2: Estimate rental-supported property value from the target cap rate.
-- Income approach: estimated value = NOI / target cap rate.
-- This is a simplified income-based valuation, NOT a comparable-sales appraisal.
CREATE VIEW v_rental_valuation AS
SELECT *,
       ROUND(annual_noi / target_cap_rate, 2) AS income_based_property_value,
       ROUND(annual_noi / target_cap_rate - purchase_price, 2) AS value_minus_price,
       ROUND(100.0 * (annual_noi / target_cap_rate - purchase_price) /
             purchase_price, 2) AS value_gap_pct,
       CASE
           WHEN annual_cash_flow < 0 THEN 'Negative Cash Flow'
           WHEN annual_noi / target_cap_rate >= purchase_price THEN 'Income Supports Price'
           ELSE 'Positive Cash Flow, Price Above Income Value'
       END AS investment_assessment
FROM v_rental_cash_flow;

-- CHANGE #3: Rank properties by cash-on-cash return.
CREATE VIEW v_rental_rankings AS
SELECT property_id, property_name, purchase_price, monthly_market_rent,
       annual_operating_costs, annual_noi, annual_debt_service,
       annual_cash_flow, cap_rate_pct, cash_on_cash_return_pct,
       income_based_property_value, value_minus_price, investment_assessment,
       RANK() OVER (ORDER BY cash_on_cash_return_pct DESC) AS profitability_rank
FROM v_rental_valuation;

-- AFTER: compare profitability and rental-supported value across properties.
SELECT * FROM v_rental_rankings ORDER BY profitability_rank;

-- Optional: examine the complete expense and financing breakdown.
-- SELECT * FROM v_rental_cash_flow ORDER BY property_id;

-- Optional: properties with positive cash flow and a price supported by rent.
-- SELECT property_name, purchase_price, income_based_property_value,
--        annual_cash_flow, cash_on_cash_return_pct
-- FROM v_rental_valuation
-- WHERE annual_cash_flow > 0 AND income_based_property_value >= purchase_price;

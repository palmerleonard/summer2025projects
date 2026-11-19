
# SQL LLM Experimentation

1) Home Buyer Data Cleaning (SQL)

What the project does:
- Cleans messy buyer data so it follows the same rules.
- Fixes name spacing and letter case, converts state names to two-letter codes, formats phone numbers, and turns dates into YYYY-MM-DD.
- Includes “before vs. after” checks so you can see the changes clearly.

Why the project is useful:
- Clean data is easier to search, join, and analyze.
- Teams can trust the numbers and make faster decisions.

File: homebuyers_data_cleaning.sql

---

2) NBA Player Metric Backfill — True Shooting % (TS%)

What the project does:
- Fills in a new stat called True Shooting Percentage (ts_pct) using the formula: PTS / (2 × (FGA + 0.44 × FTA)).
- Adds a simple view to rank players by efficiency for each season.

Why the project is useful:
- Lets you compare players more fairly, not just by points.
- Reduces missing data so charts and dashboards are more complete.

File: nba_players_metric_update.sql

---

3) Discounted Cash Flow (DCF) Analysis (SQL)

What the project does:
- Analyzes projected financial data to estimate the value of investment projects.
- Calculates free cash flow using revenue, operating costs, taxes, depreciation, capital expenditures, and working capital.
- Discounts future cash flows and calculates terminal value to estimate enterprise value.

Why the project is useful:
- Helps investors and businesses estimate the value of future cash flows.
- Supports investment decisions by comparing projected financial performance and valuation.

File: discounted_cash_flow_analysis.sql

---

4) Rental Property Profitability and Housing Valuation (SQL)

What the project does:
- Analyzes residential housing prices and rental income to determine investment profitability.
- Calculates operating expenses, net operating income (NOI), capitalization rates, annual cash flow, and cash-on-cash returns.
- Estimates income-based property values and ranks properties based on financial performance.

Why the project is useful:
- Helps real estate investors compare property prices against potential rental income.
- Identifies profitable and unprofitable rental properties based on operating costs, financing, and expected returns.

File: rental_property_profitability_analysis.sql

---

Note: Each SQL file includes comments explaining the calculations and queries used to analyze the data.

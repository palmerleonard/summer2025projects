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

Note: Each SQL file has comments showing what to run to see the “before” and “after” results.

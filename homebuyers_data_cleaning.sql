-- File: homebuyers_data_cleaning.sql
-- Purpose: Demonstrate data cleaning that clearly changes stored values for home buyer records.

-- Setup (toy example you can run in SQLite/Postgres)
DROP TABLE IF EXISTS home_buyers;
CREATE TABLE home_buyers (
    buyer_id INTEGER PRIMARY KEY,
    full_name TEXT,
    state TEXT,
    close_date TEXT,   -- messy text date
    phone TEXT
);

-- Seed messy data
INSERT INTO home_buyers (buyer_id, full_name, state, close_date, phone) VALUES
(1, '  alice  smith ', 'florida', '03/7/2025', '(615) 555-0101 '),
(2, 'BOB JOHNSON', 'tn', '2025-7-4', '615.555.0102'),
(3, 'Mary  O''Brien', 'Ky', '7/14/25', '615 555 0103');

-- BEFORE: inspect messy values
-- (Run this SELECT to see pre-cleaning state)
-- SELECT buyer_id, full_name, state, close_date, phone FROM home_buyers ORDER BY buyer_id;

-- CHANGE #1: Normalize names (trim, proper case), states (2-letter uppercase), phones (digits only), dates (YYYY-MM-DD)
-- Note: Replace functions with equivalents for your SQL dialect.
-- Names: trim spaces + title case (example for Postgres: initcap)
UPDATE home_buyers SET full_name = TRIM(full_name);
-- Example (SQLite lacks initcap by default) — keep simple case normalization:
UPDATE home_buyers SET full_name = 
    UPPER(SUBSTR(full_name,1,1)) || LOWER(SUBSTR(full_name,2));

-- States to two-letter uppercase mapping (toy mapper)
UPDATE home_buyers
SET state = UPPER(CASE
    WHEN LOWER(state) IN ('florida','fl') THEN 'FL'
    WHEN LOWER(state) IN ('tennessee','tn') THEN 'TN'
    WHEN LOWER(state) IN ('kentucky','ky') THEN 'KY'
    ELSE state
END);

-- Phones to digits only
UPDATE home_buyers
SET phone = REPLACE(REPLACE(REPLACE(REPLACE(phone,'(',''),')',''),'-',''),'.','');
UPDATE home_buyers
SET phone = REPLACE(phone,' ','');  -- remove spaces
-- Standardize to E.164-like (assume US)
UPDATE home_buyers
SET phone = CASE WHEN LENGTH(phone)=10 THEN '+1' || phone ELSE phone END;

-- Dates to ISO
-- Try to coerce common patterns; in strict systems you’d parse with TO_DATE/STRFTIME
UPDATE home_buyers
SET close_date = CASE
    WHEN close_date LIKE '__/__/____' THEN SUBSTR(close_date,7,4)||'-'||SUBSTR(close_date,1,2)||'-'||SUBSTR(close_date,4,2)
    WHEN close_date LIKE '_/__/____'  THEN SUBSTR(close_date,6,4)||'-0'||SUBSTR(close_date,1,1)||'-'||SUBSTR(close_date,3,2)
    WHEN close_date LIKE '__/_/____'  THEN SUBSTR(close_date,7,4)||'-'||SUBSTR(close_date,1,2)||'-0'||SUBSTR(close_date,4,1)
    WHEN close_date LIKE '_/_/____'   THEN SUBSTR(close_date,6,4)||'-0'||SUBSTR(close_date,1,1)||'-0'||SUBSTR(close_date,3,1)
    WHEN close_date LIKE '____-_-_'   THEN close_date  -- already-ish ISO
    WHEN close_date LIKE '__/_/_' OR close_date LIKE '_/_/_' THEN '2025-'||
        CASE WHEN INSTR(close_date,'/')=2 THEN SUBSTR(close_date,1,2) ELSE '0'||SUBSTR(close_date,1,1) END || '-' ||
        CASE WHEN LENGTH(close_date)-INSTR(close_date,'/',1,1)=2 THEN '0'||SUBSTR(close_date,INSTR(close_date,'/',1,1)+1,1)
             ELSE SUBSTR(close_date,INSTR(close_date,'/',1,1)+1,2) END
    ELSE close_date
END;

-- AFTER: inspect cleaned values
-- SELECT buyer_id, full_name, state, close_date, phone FROM home_buyers ORDER BY buyer_id;

-- File: nba_players_metric_update.sql
-- Purpose: Demonstrate a schema + data change for NBA players by adding and backfilling a new metric (true shooting percentage).

DROP TABLE IF EXISTS nba_box;
CREATE TABLE nba_box (
    player_id INTEGER,
    season TEXT,
    fga INTEGER, fta INTEGER, pts INTEGER,
    ts_pct REAL  -- new column to be backfilled
);

-- Seed simplified shooting data (toy numbers)
INSERT INTO nba_box (player_id, season, fga, fta, pts) VALUES
(101, '2022-23', 1200, 400, 1900),
(101, '2023-24', 1100, 350, 1750),
(202, '2023-24', 900, 300, 1400);

-- BEFORE: ts_pct is NULL
-- SELECT player_id, season, ts_pct FROM nba_box ORDER BY player_id, season;

-- CHANGE: Backfill ts_pct using TS = PTS / (2 * (FGA + 0.44 * FTA))
UPDATE nba_box
SET ts_pct = ROUND( CAST(pts AS REAL) / (2.0 * (fga + 0.44 * fta)), 4);

-- AFTER: ts_pct is populated
-- SELECT player_id, season, ts_pct FROM nba_box ORDER BY player_id, season;

-- Optional: Create a view to expose ranking by ts_pct per season
DROP VIEW IF EXISTS v_ts_leaders;
CREATE VIEW v_ts_leaders AS
SELECT season, player_id, ts_pct,
       RANK() OVER (PARTITION BY season ORDER BY ts_pct DESC) AS ts_rank
FROM nba_box;

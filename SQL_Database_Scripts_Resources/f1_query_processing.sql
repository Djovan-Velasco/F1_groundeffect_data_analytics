USE f1;

-- Query 1 EXPLAIN ANALYZE
EXPLAIN
WITH rain_conditions AS (
    SELECT
        s.year,
        l.lap_id,
        l.lap_time_ms,
        (
            SELECT w.rainfall_flag
            FROM Weather w
            WHERE w.session_id = l.session_id
              AND w.timestamp <= l.lap_start_time
            ORDER BY w.timestamp DESC
            LIMIT 1
        ) AS is_raining
    FROM Laps l
    JOIN Sessions s ON l.session_id = s.session_id
    WHERE s.grand_prix = 'Sao Paulo Grand Prix'
      AND s.year BETWEEN 2022 AND 2025
      AND l.lap_time_ms IS NOT NULL
      AND l.lap_start_time IS NOT NULL
)
SELECT
    year,
    COUNT(CASE WHEN is_raining = 1 THEN 1 END) AS wet_laps,
    ROUND(AVG(CASE WHEN is_raining = 1 THEN lap_time_ms END) / 1000.0, 3) AS avg_wet_lap_sec,
    COUNT(CASE WHEN is_raining = 0 THEN 1 END) AS dry_laps,
    ROUND(AVG(CASE WHEN is_raining = 0 THEN lap_time_ms END) / 1000.0, 3) AS avg_dry_lap_sec,
    ROUND(
        (AVG(CASE WHEN is_raining = 1 THEN lap_time_ms END) -
         AVG(CASE WHEN is_raining = 0 THEN lap_time_ms END)) / 1000.0,
        3
    ) AS wet_minus_dry_sec
FROM rain_conditions
GROUP BY year
ORDER BY year;

EXPLAIN ANALYZE
WITH rain_conditions AS (
    SELECT
        s.year,
        l.lap_id,
        l.lap_time_ms,
        (
            SELECT w.rainfall_flag
            FROM Weather w
            WHERE w.session_id = l.session_id
              AND w.timestamp <= l.lap_start_time
            ORDER BY w.timestamp DESC
            LIMIT 1
        ) AS is_raining
    FROM Laps l
    JOIN Sessions s ON l.session_id = s.session_id
    WHERE s.grand_prix = 'Sao Paulo Grand Prix'
      AND s.year BETWEEN 2022 AND 2025
      AND l.lap_time_ms IS NOT NULL
      AND l.lap_start_time IS NOT NULL
)
SELECT
    year,
    COUNT(CASE WHEN is_raining = 1 THEN 1 END) AS wet_laps,
    ROUND(AVG(CASE WHEN is_raining = 1 THEN lap_time_ms END) / 1000.0, 3) AS avg_wet_lap_sec,
    COUNT(CASE WHEN is_raining = 0 THEN 1 END) AS dry_laps,
    ROUND(AVG(CASE WHEN is_raining = 0 THEN lap_time_ms END) / 1000.0, 3) AS avg_dry_lap_sec,
    ROUND(
        (AVG(CASE WHEN is_raining = 1 THEN lap_time_ms END) -
         AVG(CASE WHEN is_raining = 0 THEN lap_time_ms END)) / 1000.0,
        3
    ) AS wet_minus_dry_sec
FROM rain_conditions
GROUP BY year
ORDER BY year;

-- indexes
-- CREATE INDEX idx_weather_session_ts_rain ON Weather (session_id, timestamp, rainfall_flag);

-- Rerun
-- EXPLAIN
-- WITH rain_conditions AS (
--     SELECT
--         s.year,
--         l.lap_id,
--         l.lap_time_ms,
--         (
--             SELECT w.rainfall_flag
--             FROM Weather w
--             WHERE w.session_id = l.session_id
--               AND w.timestamp <= l.lap_start_time
--             ORDER BY w.timestamp DESC
--             LIMIT 1
--         ) AS is_raining
--     FROM Laps l
--     JOIN Sessions s ON l.session_id = s.session_id
--     WHERE s.grand_prix = 'Sao Paulo Grand Prix'
--       AND s.year BETWEEN 2022 AND 2025
--       AND l.lap_time_ms IS NOT NULL
--       AND l.lap_start_time IS NOT NULL
-- )
-- SELECT
--     year,
--     COUNT(CASE WHEN is_raining = 1 THEN 1 END) AS wet_laps,
--     ROUND(AVG(CASE WHEN is_raining = 1 THEN lap_time_ms END) / 1000.0, 3) AS avg_wet_lap_sec,
--     COUNT(CASE WHEN is_raining = 0 THEN 1 END) AS dry_laps,
--     ROUND(AVG(CASE WHEN is_raining = 0 THEN lap_time_ms END) / 1000.0, 3) AS avg_dry_lap_sec,
--     ROUND(
--         (AVG(CASE WHEN is_raining = 1 THEN lap_time_ms END) -
--          AVG(CASE WHEN is_raining = 0 THEN lap_time_ms END)) / 1000.0,
--         3
--     ) AS wet_minus_dry_sec
-- FROM rain_conditions
-- GROUP BY year
-- ORDER BY year;

-- Query 2 EXPLAIN ANALYZE
EXPLAIN
SELECT
    l.stint_number,
    l.tyre_compound,
    l.tyre_age,
    ROUND(l.lap_time_ms / 1000.0, 3) AS lap_time_sec,
    ROUND(
        (l.lap_time_ms - LAG(l.lap_time_ms) OVER (
            PARTITION BY l.stint_number ORDER BY l.tyre_age
        )) / 1000.0,
        3
    ) AS diff_prev_lap_sec
FROM Laps l
JOIN Sessions s ON l.session_id = s.session_id
JOIN Drivers d  ON l.driver_id = d.driver_id
WHERE s.year = 2024
  AND s.grand_prix = 'Azerbaijan Grand Prix'
  AND d.abbreviation = 'LEC'
  AND l.lap_time_ms IS NOT NULL
ORDER BY l.stint_number ASC, l.tyre_age ASC;
EXPLAIN ANALYZE
SELECT
    l.stint_number,
    l.tyre_compound,
    l.tyre_age,
    ROUND(l.lap_time_ms / 1000.0, 3) AS lap_time_sec,
    ROUND(
        (l.lap_time_ms - LAG(l.lap_time_ms) OVER (
            PARTITION BY l.stint_number ORDER BY l.tyre_age
        )) / 1000.0,
        3
    ) AS diff_prev_lap_sec
FROM Laps l
JOIN Sessions s ON l.session_id = s.session_id
JOIN Drivers d  ON l.driver_id = d.driver_id
WHERE s.year = 2024
  AND s.grand_prix = 'Azerbaijan Grand Prix'
  AND d.abbreviation = 'LEC'
  AND l.lap_time_ms IS NOT NULL
ORDER BY l.stint_number ASC, l.tyre_age ASC; 

-- indexes
-- CREATE INDEX idx_sessions_gp_year ON Sessions(grand_prix, year);
-- CREATE INDEX idx_laps_session_driver_stint_tyre ON laps (session_id, driver_id, stint_number, tyre_age);

-- Rerun
-- EXPLAIN
-- SELECT
--     l.stint_number,
--     l.tyre_compound,
--     l.tyre_age,
--     ROUND(l.lap_time_ms / 1000.0, 3) AS lap_time_sec,
--     ROUND(
--         (l.lap_time_ms - LAG(l.lap_time_ms) OVER (
--             PARTITION BY l.stint_number ORDER BY l.tyre_age
--         )) / 1000.0,
--         3
--     ) AS diff_prev_lap_sec
-- FROM Laps l
-- JOIN Sessions s ON l.session_id = s.session_id
-- JOIN Drivers d  ON l.driver_id = d.driver_id
-- WHERE s.year = 2024
--   AND s.grand_prix = 'Azerbaijan Grand Prix'
--   AND d.abbreviation = 'LEC'
--   AND l.lap_time_ms IS NOT NULL
-- ORDER BY l.stint_number ASC, l.tyre_age ASC;
-- EXPLAIN ANALYZE
-- SELECT
--     l.stint_number,
--     l.tyre_compound,
--     l.tyre_age,
--     ROUND(l.lap_time_ms / 1000.0, 3) AS lap_time_sec,
--     ROUND(
--         (l.lap_time_ms - LAG(l.lap_time_ms) OVER (
--             PARTITION BY l.stint_number ORDER BY l.tyre_age
--         )) / 1000.0,
--         3
--     ) AS diff_prev_lap_sec
-- FROM Laps l
-- JOIN Sessions s ON l.session_id = s.session_id
-- JOIN Drivers d  ON l.driver_id = d.driver_id
-- WHERE s.year = 2024
--   AND s.grand_prix = 'Azerbaijan Grand Prix'
--   AND d.abbreviation = 'LEC'
--   AND l.lap_time_ms IS NOT NULL
-- ORDER BY l.stint_number ASC, l.tyre_age ASC; 

-- Query 3 EXPLAIN ANALYZE
EXPLAIN
SELECT
    CASE
        WHEN r.starting_grid <= 10 THEN 'Inside Top 10'
        ELSE 'Outside Top 10'
    END AS pos_bucket,
    COUNT(*) AS driver_count,
    ROUND(AVG(CAST(r.starting_grid AS SIGNED) - CAST(r.finishing_pos AS SIGNED)), 1) AS avg_positions_gained
FROM Results r
JOIN Sessions s ON r.session_id = s.session_id
WHERE s.year = 2025
  AND s.grand_prix = 'Las Vegas Grand Prix'
  AND r.finishing_pos IS NOT NULL
  AND r.status IN ('Finished', 'Lapped')
GROUP BY pos_bucket;

EXPLAIN ANALYZE
SELECT
    CASE
        WHEN r.starting_grid <= 10 THEN 'Inside Top 10'
        ELSE 'Outside Top 10'
    END AS pos_bucket,
    COUNT(*) AS driver_count,
    ROUND(AVG(CAST(r.starting_grid AS SIGNED) - CAST(r.finishing_pos AS SIGNED)), 1) AS avg_positions_gained
FROM Results r
JOIN Sessions s ON r.session_id = s.session_id
WHERE s.year = 2025
  AND s.grand_prix = 'Las Vegas Grand Prix'
  AND r.finishing_pos IS NOT NULL
  AND r.status IN ('Finished', 'Lapped')
GROUP BY pos_bucket;


-- Query 4 EXPLAIN ANALYZE
EXPLAIN
WITH top_speeds AS (
    SELECT
        l.session_id,
        l.driver_id,
        MAX(t.speed_kmh) AS max_speed_kmh
    FROM Telemetry t
    JOIN Laps l ON t.lap_id = l.lap_id
    GROUP BY l.session_id, l.driver_id
)
SELECT
    d.abbreviation,
    COUNT(*) AS races,
    ROUND(AVG(ts.max_speed_kmh), 2) AS avg_top_speed_kmh
FROM top_speeds ts
JOIN Drivers d ON ts.driver_id = d.driver_id
GROUP BY d.driver_id, d.abbreviation
ORDER BY avg_top_speed_kmh DESC
LIMIT 3;

EXPLAIN ANALYZE
WITH top_speeds AS (
    SELECT
        l.session_id,
        l.driver_id,
        MAX(t.speed_kmh) AS max_speed_kmh
    FROM Telemetry t
    JOIN Laps l ON t.lap_id = l.lap_id
    GROUP BY l.session_id, l.driver_id
)
SELECT
    d.abbreviation,
    COUNT(*) AS races,
    ROUND(AVG(ts.max_speed_kmh), 2) AS avg_top_speed_kmh
FROM top_speeds ts
JOIN Drivers d ON ts.driver_id = d.driver_id
GROUP BY d.driver_id, d.abbreviation
ORDER BY avg_top_speed_kmh DESC
LIMIT 3;

-- indexes
-- CREATE INDEX idx_telemetry_lap_speed ON Telemetry (lap_id, speed_kmh);

-- Rerun

-- EXPLAIN
-- WITH top_speeds AS (
--     SELECT
--         l.session_id,
--         l.driver_id,
--         MAX(t.speed_kmh) AS max_speed_kmh
--     FROM Telemetry t
--     JOIN Laps l ON t.lap_id = l.lap_id
--     GROUP BY l.session_id, l.driver_id
-- )
-- SELECT
--     d.abbreviation,
--     COUNT(*) AS races,
--     ROUND(AVG(ts.max_speed_kmh), 2) AS avg_top_speed_kmh
-- FROM top_speeds ts
-- JOIN Drivers d ON ts.driver_id = d.driver_id
-- GROUP BY d.driver_id, d.abbreviation
-- ORDER BY avg_top_speed_kmh DESC
-- LIMIT 3;

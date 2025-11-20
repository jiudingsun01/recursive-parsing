WITH valid_players AS (
    SELECT
        player_id,
        debut,
        final_game
    FROM player
    WHERE debut IS NOT NULL
      AND final_game IS NOT NULL
      AND debut <> ''
      AND final_game <> ''
),
split_dates AS (
    SELECT
        player_id,
        CAST(substr(debut,1,4) AS INTEGER)  AS y1,
        CAST(substr(debut,6,2) AS INTEGER)  AS m1,
        CAST(substr(debut,9,2) AS INTEGER)  AS d1,
        CAST(substr(final_game,1,4) AS INTEGER) AS y2,
        CAST(substr(final_game,6,2) AS INTEGER) AS m2,
        CAST(substr(final_game,9,2) AS INTEGER) AS d2
    FROM valid_players
),
raw_diffs AS (
    SELECT
        player_id,
        y2 - y1                   AS yrs_raw,
        m2 - m1                   AS mos_raw,
        d2 - d1                   AS days_raw
    FROM split_dates
),
adjust_days AS (
    SELECT
        player_id,
        yrs_raw,
        CASE WHEN days_raw < 0 THEN mos_raw - 1 ELSE mos_raw END  AS mos_step,
        CASE WHEN days_raw < 0 THEN days_raw + 30 ELSE days_raw END AS days_adj
    FROM raw_diffs
),
adjust_months AS (
    SELECT
        player_id,
        CASE WHEN mos_step < 0 THEN yrs_raw - 1 ELSE yrs_raw END   AS yrs_adj,
        CASE WHEN mos_step < 0 THEN mos_step + 12 ELSE mos_step END AS mos_adj,
        days_adj
    FROM adjust_days
),
career_spans AS (
    SELECT
        player_id,
        ROUND(ABS(yrs_adj),2)                          +
        ROUND(ABS(mos_adj) / 12.0, 2)                  +
        ROUND(ABS(days_adj) / 365.0, 2)   AS span_years
    FROM adjust_months
),
average_span AS (
    SELECT AVG(span_years) AS avg_span
    FROM career_spans
)
SELECT CAST(avg_span AS FLOAT) AS average_career_span
FROM average_span;
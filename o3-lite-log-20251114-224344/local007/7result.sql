WITH player_spans AS (
    SELECT
        player_id,
        CAST(SUBSTR(debut, 1, 4) AS INTEGER)  AS debut_year,
        CAST(SUBSTR(debut, 6, 2) AS INTEGER)  AS debut_month,
        CAST(SUBSTR(debut, 9, 2) AS INTEGER)  AS debut_day,
        CAST(SUBSTR(final_game, 1, 4) AS INTEGER)  AS final_year,
        CAST(SUBSTR(final_game, 6, 2) AS INTEGER)  AS final_month,
        CAST(SUBSTR(final_game, 9, 2) AS INTEGER)  AS final_day
    FROM player
    WHERE debut <> '' AND final_game <> ''
),
diffs AS (
    SELECT
        player_id,
        ABS(final_year  - debut_year)  AS years_diff,
        ABS(final_month - debut_month) AS months_diff,
        ABS(final_day   - debut_day)   AS days_diff
    FROM player_spans
),
spans AS (
    SELECT
        player_id,
        ROUND(years_diff, 2) +
        ROUND(months_diff / 12.0, 2) +
        ROUND(days_diff   / 365.0, 2) AS career_span
    FROM diffs
)
SELECT ROUND(AVG(career_span), 4) AS average_career_span_years
FROM   spans;
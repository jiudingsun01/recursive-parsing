WITH valid_dates AS (
    SELECT
        player_id,
        substr(debut,1,10)  AS debut_date,
        substr(final_game,1,10) AS final_date
    FROM player
    WHERE debut IS NOT NULL 
      AND final_game IS NOT NULL
      AND length(debut) = 10 
      AND length(final_game) = 10
),
date_parts AS (
    SELECT
        player_id,
        abs(CAST(strftime('%Y', final_date) AS INTEGER) - CAST(strftime('%Y', debut_date) AS INTEGER))  AS yr_diff,
        abs(CAST(strftime('%m', final_date) AS INTEGER) - CAST(strftime('%m', debut_date) AS INTEGER))  AS mo_diff,
        abs(CAST(strftime('%d', final_date) AS INTEGER) - CAST(strftime('%d', debut_date) AS INTEGER))  AS day_diff
    FROM valid_dates
),
career_spans AS (
    SELECT
        player_id,
        ROUND(yr_diff, 2)                           -- years part
        + ROUND(mo_diff / 12.0, 2)                  -- months part converted to years
        + ROUND(day_diff / 365.0, 2) AS span_years  -- days part converted to years
    FROM date_parts
)
SELECT ROUND(AVG(span_years), 4) AS average_career_span
FROM career_spans;
WITH player_dates AS (
    SELECT
        player_id,
        debut,
        final_game,
        CAST(substr(debut,1,4) AS INTEGER)       AS d_year,
        CAST(substr(debut,6,2) AS INTEGER)       AS d_month,
        CAST(substr(debut,9,2) AS INTEGER)       AS d_day,
        CAST(substr(final_game,1,4) AS INTEGER)  AS f_year,
        CAST(substr(final_game,6,2) AS INTEGER)  AS f_month,
        CAST(substr(final_game,9,2) AS INTEGER)  AS f_day
    FROM player
    WHERE debut IS NOT NULL AND debut <> ''
      AND final_game IS NOT NULL AND final_game <> ''
),
-- first work out raw month difference to help with later corrections
month_calcs AS (
    SELECT
        player_id,
        debut,
        final_game,
        (f_year - d_year)              AS yrs_raw,
        (f_month - d_month)            AS mos_raw,
        (f_day   - d_day)              AS days_raw,
        -- total months difference (ignoring days for the moment)
        (f_year - d_year) * 12 + (f_month - d_month) AS months_total
    FROM player_dates
),
-- adjust for negative day differences (borrow a month when needed)
adjusted AS (
    SELECT
        mc.player_id,
        mc.debut,
        mc.final_game,
        CASE
            WHEN mc.days_raw < 0 THEN mc.months_total - 1
            ELSE mc.months_total
        END                                         AS adj_months_total,
        CASE
            WHEN mc.days_raw >= 0 THEN mc.days_raw
            ELSE
                -- number of days in the month preceding final_game
                (CAST(strftime('%d', date(mc.final_game,'start of month','-1 day')) AS INTEGER)
                 + mc.days_raw)
        END                                         AS adj_days
    FROM month_calcs mc
),
-- split adjusted total months into years and remaining months
split_parts AS (
    SELECT
        player_id,
        (adj_months_total / 12)                               AS years_part,
        (adj_months_total % 12)                               AS months_part,
        adj_days                                              AS days_part
    FROM adjusted
),
-- convert to span in fractional years, rounding each component to two decimals
spans AS (
    SELECT
        player_id,
        ROUND(CAST(years_part  AS REAL),2)                                       -- years
      + ROUND(CAST(months_part AS REAL)/12.0,2)                                  -- months to years
      + ROUND(CAST(days_part   AS REAL)/365.0,2) AS career_span
    FROM split_parts
)
SELECT ROUND(AVG(career_span),4) AS average_career_span
FROM spans;
WITH vp AS (  -- players with valid debut and final dates
    SELECT
        player_id,
        DATE(debut)      AS debut_date,
        DATE(final_game) AS final_date
    FROM player
    WHERE debut <> '' AND final_game <> ''
),
years_calc AS (  -- full years component
    SELECT
        player_id,
        debut_date,
        final_date,
        (CAST(strftime('%Y', final_date) AS INTEGER) -
         CAST(strftime('%Y', debut_date)  AS INTEGER) -
         CASE WHEN strftime('%m%d', final_date) < strftime('%m%d', debut_date) THEN 1 ELSE 0 END
        ) AS yrs
    FROM vp
),
months_prep AS (  -- helper to get date after removing full years
    SELECT
        player_id,
        debut_date,
        final_date,
        yrs,
        DATE(debut_date, printf('+%d years', yrs)) AS date_after_years
    FROM years_calc
),
months_calc AS (  -- full months component
    SELECT
        player_id,
        debut_date,
        final_date,
        yrs,
        (
          (CAST(strftime('%m', final_date) AS INTEGER) -
           CAST(strftime('%m', date_after_years) AS INTEGER)) -
          CASE WHEN CAST(strftime('%d', final_date) AS INTEGER) <
                     CAST(strftime('%d', date_after_years) AS INTEGER) THEN 1 ELSE 0 END
        ) AS mos
    FROM months_prep
),
days_calc AS (  -- remaining days component
    SELECT
        player_id,
        yrs,
        mos,
        CAST(
            julianday(final_date) -
            julianday(DATE(debut_date,
                           printf('+%d years', yrs),
                           printf('+%d months', mos)))
            AS INTEGER
        ) AS days
    FROM months_calc
),
spans AS (  -- combine rounded components into span length
    SELECT
        player_id,
        ROUND(ABS(yrs),         2)                 AS year_comp,
        ROUND(ABS(mos) / 12.0,  2)                 AS month_comp,
        ROUND(ABS(days) / 365.0, 2)                AS day_comp,
        ROUND(ABS(yrs),         2) +
        ROUND(ABS(mos) / 12.0,  2) +
        ROUND(ABS(days) / 365.0, 2)                AS span_years
    FROM days_calc
)
SELECT
    ROUND(AVG(span_years), 4) AS average_single_career_span_years
FROM spans;
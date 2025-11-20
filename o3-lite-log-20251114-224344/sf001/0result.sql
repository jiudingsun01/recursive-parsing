-- Daily U.S. postal-code snowfall amounts > 6 inches
-- for the 7-day period immediately following the first two
-- full weeks of the previous year (Jan 15 – Jan 21, 2023)

WITH date_window AS (
    SELECT
        /* First day of previous year */
        DATE_TRUNC('YEAR', DATEADD(YEAR, -1, CURRENT_DATE()))        AS year_start,
        /* Start of the week after the first two full weeks */
        DATEADD(DAY, 14, DATE_TRUNC('YEAR', DATEADD(YEAR, -1, CURRENT_DATE()))) AS start_date
)
SELECT
    "POSTAL_CODE",
    "DATE_VALID_STD"            AS "DATE",
    ROUND("TOT_SNOWFALL_IN", 4) AS "SNOWFALL_IN"
FROM
    "GLOBAL_WEATHER__CLIMATE_DATA_FOR_BI"."STANDARD_TILE"."HISTORY_DAY"  hd
    JOIN date_window dw
      ON hd."DATE_VALID_STD" BETWEEN dw.start_date
                                 AND DATEADD(DAY, 6, dw.start_date)   -- 7-day span
WHERE
      hd."COUNTRY" = 'US'
  AND hd."TOT_SNOWFALL_IN" > 6
ORDER BY
    "POSTAL_CODE",
    "DATE_VALID_STD";
WITH months AS (
    /* create one row per month from 2008-01 to 2022-12 (15*12 = 180 rows) */
    SELECT DATEADD(month, seq4(), TO_DATE('2008-01-01')) AS month_start
    FROM TABLE(GENERATOR(ROWCOUNT => 12*15))
), filings AS (
    /* keep only U.S. publications whose abstract contains ‘internet of things’ */
    SELECT
        TO_DATE(TO_CHAR("filing_date"), 'YYYYMMDD')     AS filing_date
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'US'
      AND "filing_date" BETWEEN 20080101 AND 20221231
      AND "abstract_localized" IS NOT NULL
      AND "abstract_localized"::string ILIKE '%internet of things%'
), filings_per_month AS (
    SELECT DATE_TRUNC('month', filing_date) AS month_start,
           COUNT(*)                         AS cnt
    FROM filings
    GROUP BY 1
)
SELECT TO_CHAR(m.month_start, 'YYYY-MM')      AS month,
       COALESCE(f.cnt, 0)                     AS publications
FROM months AS m
LEFT JOIN filings_per_month AS f
       ON m.month_start = f.month_start
ORDER BY m.month_start;
WITH months AS (
    /* create a list of all months from 2008-01 to 2022-12 */
    SELECT DATEADD(month, seq4(), TO_DATE('2008-01-01')) AS month_first
    FROM TABLE(GENERATOR(ROWCOUNT => 180))               -- 15 years * 12 months
),
iot_filings AS (
    /* U.S. publications whose abstract contains 'internet of things' */
    SELECT 
        TO_DATE(TO_CHAR("filing_date"), 'YYYYMMDD') AS filing_dt
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'US'
      AND "filing_date" BETWEEN 20080101 AND 20221231
      AND LOWER("abstract_localized"::STRING) LIKE '%internet of things%'
),
iot_by_month AS (
    /* count filings per month */
    SELECT 
        DATE_TRUNC('month', filing_dt) AS month_first,
        COUNT(*) AS filings
    FROM iot_filings
    GROUP BY 1
)
SELECT
    m.month_first,
    COALESCE(f.filings, 0) AS filings
FROM months m
LEFT JOIN iot_by_month f
       ON m.month_first = f.month_first
ORDER BY m.month_first;
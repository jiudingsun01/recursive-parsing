WITH month_series AS (
    /* 180 months from Jan-2008 through Dec-2022 */
    SELECT DATEADD(month, seq4(), DATE '2008-01-01') AS month_start
    FROM TABLE(GENERATOR(ROWCOUNT => 180))
), iot_pubs AS (
    /* U.S. publications whose abstract contains the phrase “internet of things” */
    SELECT
        DATE_TRUNC('month', TO_DATE("filing_date"::TEXT,'YYYYMMDD')) AS month_start,
        COUNT(*) AS pub_count
    FROM PATENTS.PATENTS.PUBLICATIONS
    WHERE "country_code" = 'US'
      AND "filing_date" BETWEEN 20080101 AND 20221231
      AND TO_VARCHAR("abstract_localized") ILIKE '%internet of things%'
    GROUP BY month_start
)
SELECT
    TO_CHAR(ms.month_start, 'YYYY-MM')     AS "month",
    COALESCE(ip.pub_count, 0)              AS "iot_publications"
FROM month_series ms
LEFT JOIN iot_pubs ip
       ON ms.month_start = ip.month_start
ORDER BY ms.month_start;
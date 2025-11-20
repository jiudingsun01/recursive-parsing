WITH month_list AS (
    /* One row per month from 2008-01 to 2022-12 (15*12 = 180 months) */
    SELECT DATEADD(
               month,
               SEQ4(),                -- 0 … 179
               TO_DATE('2008-01-01')
           ) AS month_start
    FROM TABLE(GENERATOR(ROWCOUNT => 180))
),
iot_pubs AS (
    /* US publications whose abstract contains “internet of things” */
    SELECT
        TO_DATE(TO_VARCHAR(p."filing_date"), 'YYYYMMDD') AS filing_date
    FROM "PATENTS"."PATENTS"."PUBLICATIONS" p,
         LATERAL FLATTEN(input => p."abstract_localized") f
    WHERE p."country_code" = 'US'
      AND p."filing_date" BETWEEN 20080101 AND 20221231
      AND LOWER(f.value:"text"::STRING) LIKE '%internet of things%'
)
SELECT
    TO_CHAR(m.month_start, 'YYYY-MM') AS month,
    COUNT(ip.filing_date)             AS num_publications
FROM month_list m
LEFT JOIN iot_pubs ip
       ON DATE_TRUNC('month', ip.filing_date) = m.month_start
GROUP BY m.month_start
ORDER BY m.month_start;
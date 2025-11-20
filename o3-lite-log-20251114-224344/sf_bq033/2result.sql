WITH
    -- 1. Generate a list of every month from 2008-01 to 2022-12 (inclusive)
    months AS (
        SELECT DATEADD(month, seq4(), DATE '2008-01-01') AS month_start
        FROM TABLE(GENERATOR(rowcount => 180))  -- 15 years * 12 months
    ),

    -- 2. Count U.S. publications whose abstract contains “internet of things”
    iot_us AS (
        SELECT
            DATE_TRUNC(
                'month',
                TO_DATE("filing_date"::string, 'YYYYMMDD')
            ) AS month_start,
            COUNT(DISTINCT "publication_number") AS cnt
        FROM PATENTS.PATENTS.PUBLICATIONS
        WHERE "country_code" = 'US'
          AND "filing_date" BETWEEN 20080101 AND 20221231
          AND LOWER(TO_VARCHAR("abstract_localized")) LIKE '%internet of things%'
        GROUP BY 1
    )

-- 3. Combine the full calendar with the counts, filling missing months with zero
SELECT
    m.month_start,
    COALESCE(i.cnt, 0) AS us_iot_publications_filed
FROM months m
LEFT JOIN iot_us i
       ON m.month_start = i.month_start
ORDER BY m.month_start;
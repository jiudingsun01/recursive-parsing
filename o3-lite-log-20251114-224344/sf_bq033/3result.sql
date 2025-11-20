WITH
    -- list of all months from 2008-01 to 2022-12
    months AS (
        SELECT
            DATEADD(month, seq4(), '2008-01-01'::DATE) AS month_start
        FROM TABLE(GENERATOR(ROWCOUNT => 180))               -- 15 years * 12 months
    ),

    -- count U.S. publications whose abstract contains “internet of things”
    counts AS (
        SELECT
            DATE_TRUNC('month',
                       TO_DATE("filing_date"::VARCHAR, 'YYYYMMDD')
                      )                                       AS month_start,
            COUNT(*)                                          AS cnt
        FROM PATENTS.PATENTS.PUBLICATIONS
        WHERE "country_code" = 'US'
          AND "filing_date" BETWEEN 20080101 AND 20221231
          AND "abstract_localized" IS NOT NULL
          AND LOWER("abstract_localized"::STRING) LIKE '%internet of things%'
        GROUP BY month_start
    )

-- combine the two to include months with zero filings
SELECT
    TO_CHAR(m.month_start, 'YYYY-MM')        AS filing_month,
    COALESCE(c.cnt, 0)                       AS publication_count
FROM months AS m
LEFT JOIN counts AS c
       ON m.month_start = c.month_start
ORDER BY m.month_start;
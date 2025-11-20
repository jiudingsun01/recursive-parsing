WITH month_grid AS (                                                    -- 180 months from 2008-01 to 2022-12
    SELECT DATEADD(month, SEQ4(), DATE '2008-01-01') AS month_start
    FROM   TABLE(GENERATOR(ROWCOUNT => 180))
),
iot_filings AS (                                                        -- US filings mentioning “internet of things”
    SELECT DATE_TRUNC('month',
                      TO_DATE("filing_date"::STRING, 'YYYYMMDD')) AS month_start,
           COUNT(*)                                              AS filings
    FROM   PATENTS.PATENTS.PUBLICATIONS
    WHERE  "country_code" = 'US'
      AND  "filing_date" BETWEEN 20080101 AND 20221231
      AND  CAST("abstract_localized" AS STRING) ILIKE '%internet of things%'
    GROUP BY 1
)
SELECT TO_CHAR(g.month_start, 'YYYY-MM') AS month,
       COALESCE(f.filings, 0)            AS filings
FROM   month_grid g
LEFT   JOIN iot_filings f
       ON g.month_start = f.month_start
ORDER  BY g.month_start;
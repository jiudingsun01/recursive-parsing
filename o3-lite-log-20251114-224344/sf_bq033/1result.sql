WITH months AS (  -- create monthly skeleton from 2008-01 to 2022-12
    SELECT DATE_TRUNC('month',
                      DATEADD(month, seq4(), DATE '2008-01-01')
                     ) AS month_start
    FROM TABLE(GENERATOR(ROWCOUNT => 180))      -- 15 years × 12 = 180 months
), iot_pubs AS (  -- US filings whose abstract contains “internet of things”
    SELECT
        DATE_TRUNC('month',
                   TO_DATE("filing_date"::STRING, 'YYYYMMDD')
                  ) AS month_start,
        COUNT(*) AS num_pubs
    FROM PATENTS.PATENTS.PUBLICATIONS p,
         LATERAL FLATTEN(input => p."abstract_localized") f   -- look inside each language entry
    WHERE p."country_code" = 'US'
      AND p."filing_date" BETWEEN 20080101 AND 20221231
      AND LOWER(f.value:"text"::STRING) LIKE '%internet of things%'
    GROUP BY 1
)
SELECT
    m.month_start,
    COALESCE(i.num_pubs, 0) AS num_pubs
FROM months m
LEFT JOIN iot_pubs i
       ON m.month_start = i.month_start
ORDER BY m.month_start;
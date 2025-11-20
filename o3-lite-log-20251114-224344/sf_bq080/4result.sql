WITH
-- 1. Calendar covering every day from 2018-08-30 to 2018-09-30 (32 days inclusive)
calendar AS (
    SELECT
        DATEADD(day, SEQ4(), TO_DATE('2018-08-30')) AS "date"
    FROM TABLE(GENERATOR(ROWCOUNT => 32))
),

-- 2. Daily counts of contract creations by external users vs. other contracts
daily_counts AS (
    SELECT
        CAST(TO_TIMESTAMP_NTZ("block_timestamp" / 1000000) AS DATE)            AS "date",
        SUM(CASE WHEN "trace_address" IS NULL     THEN 1 ELSE 0 END)           AS external_cnt,
        SUM(CASE WHEN "trace_address" IS NOT NULL THEN 1 ELSE 0 END)           AS internal_cnt
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "trace_type" = 'create'
      AND CAST(TO_TIMESTAMP_NTZ("block_timestamp" / 1000000) AS DATE)
            BETWEEN '2018-08-30' AND '2018-09-30'
    GROUP BY 1
)

-- 3. Join calendar with counts and calculate cumulative totals
SELECT
    c."date",
    SUM(COALESCE(d.external_cnt, 0)) 
        OVER (ORDER BY c."date") AS cumulative_external_contracts,
    SUM(COALESCE(d.internal_cnt, 0)) 
        OVER (ORDER BY c."date") AS cumulative_internal_contracts
FROM calendar AS c
LEFT JOIN daily_counts AS d
       ON c."date" = d."date"
ORDER BY c."date";
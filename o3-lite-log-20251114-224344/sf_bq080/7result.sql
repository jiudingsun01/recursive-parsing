WITH
-- 1. Generate every calendar day between 2018-08-30 and 2018-09-30 (32 days)
date_range AS (
    SELECT DATEADD(day, SEQ4(), TO_DATE('2018-08-30')) AS "DATE"
    FROM TABLE(GENERATOR(ROWCOUNT => 32))
),

-- 2. Count contract-creation traces per day, split by creator type
daily_creations AS (
    SELECT
        TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp" / 1000000)) AS "DATE",
        CASE
            WHEN "trace_address" IS NULL THEN 'EXTERNAL'
            ELSE 'CONTRACT'
        END                                                   AS "CREATOR_TYPE",
        COUNT(*)                                              AS "NEW_CNT"
    FROM CRYPTO.CRYPTO_ETHEREUM."TRACES"
    WHERE "trace_type" = 'create'
      AND TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp" / 1000000))
            BETWEEN '2018-08-30' AND '2018-09-30'
    GROUP BY 1, 2
),

-- 3. Aggregate into separate columns for each creator type
pivoted AS (
    SELECT
        "DATE",
        COALESCE(SUM(CASE WHEN "CREATOR_TYPE" = 'EXTERNAL'  THEN "NEW_CNT" END), 0) AS "NEW_EXTERNAL",
        COALESCE(SUM(CASE WHEN "CREATOR_TYPE" = 'CONTRACT' THEN "NEW_CNT" END), 0) AS "NEW_CONTRACT"
    FROM daily_creations
    GROUP BY "DATE"
),

-- 4. Ensure every date is present, filling missing days with zeros
with_zeros AS (
    SELECT
        d."DATE",
        COALESCE(p."NEW_EXTERNAL", 0) AS "NEW_EXTERNAL",
        COALESCE(p."NEW_CONTRACT", 0) AS "NEW_CONTRACT"
    FROM date_range d
    LEFT JOIN pivoted p
           ON d."DATE" = p."DATE"
),

-- 5. Compute cumulative totals
cumulative AS (
    SELECT
        "DATE",
        SUM("NEW_EXTERNAL") OVER (ORDER BY "DATE"
                                  ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS "CUMULATIVE_EXTERNAL",
        SUM("NEW_CONTRACT") OVER (ORDER BY "DATE"
                                  ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS "CUMULATIVE_CONTRACT"
    FROM with_zeros
)

-- 6. Final output
SELECT
    "DATE",
    "CUMULATIVE_EXTERNAL",
    "CUMULATIVE_CONTRACT"
FROM cumulative
ORDER BY "DATE";
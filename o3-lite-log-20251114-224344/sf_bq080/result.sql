WITH
-- 1. create a list of every calendar date in the requested range
date_range AS (
    SELECT DATEADD(day, seq4(), DATE '2018-08-30') AS "dt"
    FROM TABLE(GENERATOR(ROWCOUNT => 32))   -- 2018-08-30 … 2018-09-30  (inclusive)
),

-- 2. pull contract-creation traces for the same period and classify the creator
daily_traces AS (
    SELECT
        TO_DATE(DATEADD(second, "block_timestamp" / 1000000, '1970-01-01'))          AS "dt",
        CASE
            WHEN "trace_address" IS NULL OR TRIM("trace_address") = '' THEN 1
            ELSE 0
        END                                                                          AS "is_external"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "trace_type" = 'create'
      AND TO_DATE(DATEADD(second, "block_timestamp" / 1000000, '1970-01-01'))
            BETWEEN DATE '2018-08-30' AND DATE '2018-09-30'
),

-- 3. aggregate daily new-contract counts for each creator class
daily_counts AS (
    SELECT
        "dt",
        SUM(CASE WHEN "is_external" = 1 THEN 1 ELSE 0 END)  AS "external_count",
        SUM(CASE WHEN "is_external" = 0 THEN 1 ELSE 0 END)  AS "contract_count"
    FROM daily_traces
    GROUP BY "dt"
),

-- 4. make sure every date is present (fill missing with zeros)
all_dates AS (
    SELECT
        d."dt",
        COALESCE(c."external_count", 0) AS "external_count",
        COALESCE(c."contract_count", 0) AS "contract_count"
    FROM date_range d
    LEFT JOIN daily_counts c
           ON d."dt" = c."dt"
),

-- 5. build strictly increasing cumulative totals
cumulative AS (
    SELECT
        "dt",
        SUM("external_count") OVER (ORDER BY "dt" ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
            AS "cumulative_external",
        SUM("contract_count") OVER (ORDER BY "dt" ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
            AS "cumulative_contract"
    FROM all_dates
)

-- 6. final result
SELECT
    "dt"                        AS "DATE",
    "cumulative_external"       AS "CUMULATIVE_EXTERNAL_CONTRACTS",
    "cumulative_contract"       AS "CUMULATIVE_CONTRACT_CONTRACTS"
FROM cumulative
ORDER BY "dt";
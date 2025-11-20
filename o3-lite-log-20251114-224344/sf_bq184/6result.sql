WITH date_range AS (       -- all calendar days we need
    SELECT
        DATEADD(day, seq4(), '2017-01-01') AS "date"
    FROM TABLE(GENERATOR(ROWCOUNT => 2000))              -- 2000 > 1826 days in range
    WHERE DATEADD(day, seq4(), '2017-01-01') <= '2021-12-31'
),
create_traces AS (         -- only contract-creation traces from both chains
    SELECT
        TO_DATE(TO_TIMESTAMP("block_timestamp" / 1000000))                           AS "date",
        CASE
            WHEN "trace_address" IS NULL OR TRIM("trace_address") = '' THEN 'external'
            ELSE 'internal'
        END                                                                          AS "creator_type"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "trace_type" = 'create'

    UNION ALL

    SELECT
        TO_DATE(TO_TIMESTAMP("block_timestamp" / 1000000))                           AS "date",
        CASE
            WHEN "trace_address" IS NULL OR TRIM("trace_address") = '' THEN 'external'
            ELSE 'internal'
        END                                                                          AS "creator_type"
    FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC.TRACES
    WHERE "trace_type" = 'create'
),
daily_counts AS (          -- new contracts per day, split by creator type
    SELECT
        "date",
        SUM(CASE WHEN "creator_type" = 'external' THEN 1 ELSE 0 END) AS "external_new",
        SUM(CASE WHEN "creator_type" = 'internal' THEN 1 ELSE 0 END) AS "internal_new"
    FROM create_traces
    GROUP BY "date"
)
SELECT
    dr."date",
    /* cumulative totals that increase monotonically */
    SUM(COALESCE(dc."external_new", 0)) 
        OVER (ORDER BY dr."date" ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
        AS "cumulative_external_created",
    SUM(COALESCE(dc."internal_new", 0)) 
        OVER (ORDER BY dr."date" ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
        AS "cumulative_internal_created"
FROM date_range dr
LEFT JOIN daily_counts dc
       ON dr."date" = dc."date"
ORDER BY dr."date";
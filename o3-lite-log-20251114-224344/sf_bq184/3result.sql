/* Daily cumulative number of smart-contract creations (2017-01-01 ‑ 2021-12-31)
   ‑ “external”  : trace_address IS NULL or empty (EOA-created contracts)
   ‑ “contract”  : trace_address NOT NULL/empty (contract-created contracts) */
WITH
/* 1. Calendar of every day in the required range (inclusive).
      2017-01-01 … 2021-12-31  →  1 826 days */
dates AS (
    SELECT DATEADD(day, SEQ4(), TO_DATE('2017-01-01')) AS "date"
    FROM TABLE(GENERATOR(ROWCOUNT => 1826))
),

/* 2. Two creator categories */
categories AS (
    SELECT 'external'  AS "creator_type"
    UNION ALL
    SELECT 'contract'
),

/* 3. All CREATE traces from both chains, labelled by creator type */
create_traces AS (
    SELECT
        TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp" / 1000000))            AS "date",
        CASE
            WHEN "trace_address" IS NULL OR TRIM("trace_address") = ''
            THEN 'external' ELSE 'contract'
        END                                                               AS "creator_type"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "trace_type" = 'create'

    UNION ALL

    SELECT
        TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp" / 1000000))            AS "date",
        CASE
            WHEN "trace_address" IS NULL OR TRIM("trace_address") = ''
            THEN 'external' ELSE 'contract'
        END                                                               AS "creator_type"
    FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC.TRACES
    WHERE "trace_type" = 'create'
),

/* 4. Daily new-contract counts per category within the period */
daily_counts AS (
    SELECT
        "date",
        "creator_type",
        COUNT(*) AS "new_contracts"
    FROM create_traces
    WHERE "date" BETWEEN '2017-01-01' AND '2021-12-31'
    GROUP BY "date", "creator_type"
),

/* 5. Populate every (date, category) combination; fill missing with zero */
daily_full AS (
    SELECT
        d."date",
        c."creator_type",
        COALESCE(dc."new_contracts", 0) AS "new_contracts"
    FROM dates d
    CROSS JOIN categories c
    LEFT JOIN daily_counts dc
           ON d."date" = dc."date"
          AND c."creator_type" = dc."creator_type"
),

/* 6. Compute cumulative totals */
cumulative AS (
    SELECT
        "date",
        "creator_type",
        SUM("new_contracts") OVER (PARTITION BY "creator_type"
                                   ORDER BY "date"
                                   ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
            AS "cumulative_contracts"
    FROM daily_full
)

/* 7. Final result */
SELECT
    "date",
    "creator_type",
    "cumulative_contracts"
FROM cumulative
ORDER BY "date", "creator_type";
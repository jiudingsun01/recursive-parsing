/* ----------------------------------------------------------
   Daily cumulative counts of smart-contract creations
   (EOA-created vs contract-created)
   From 2017-01-01 through 2021-12-31
---------------------------------------------------------- */
WITH
/* 1. Calendar of every day in the range */
DATE_SERIES AS (
    SELECT d."DATE"
    FROM (
        SELECT DATEADD(day, SEQ4(), '2017-01-01') AS "DATE"
        FROM TABLE(GENERATOR(ROWCOUNT => 2000))          -- 2000 > 1826 needed
    ) d
    WHERE d."DATE" BETWEEN '2017-01-01' AND '2021-12-31'
),

/* 2. All CREATE traces from both chains */
RAW_CREATIONS AS (
    SELECT
        TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp" / 1000000)) AS "EVENT_DATE",
        "trace_address"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "trace_type" = 'create'

    UNION ALL

    SELECT
        TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp" / 1000000)) AS "EVENT_DATE",
        "trace_address"
    FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC.TRACES
    WHERE "trace_type" = 'create'
),

/* 3. Daily counts split by creator type */
DAILY_COUNTS AS (
    SELECT
        "EVENT_DATE"                                             AS "DATE",
        SUM(CASE WHEN "trace_address" IS NULL OR "trace_address" = '' 
                 THEN 1 ELSE 0 END)                              AS "EXT_CREATED",
        SUM(CASE WHEN "trace_address" IS NOT NULL 
                     AND "trace_address" <> '' 
                 THEN 1 ELSE 0 END)                              AS "CONTRACT_CREATED"
    FROM RAW_CREATIONS
    WHERE "EVENT_DATE" BETWEEN '2017-01-01' AND '2021-12-31'
    GROUP BY "EVENT_DATE"
),

/* 4. Merge with calendar to include missing days */
FULL_DAILY AS (
    SELECT
        ds."DATE",
        COALESCE(dc."EXT_CREATED",      0) AS "EXT_CREATED",
        COALESCE(dc."CONTRACT_CREATED", 0) AS "CONTRACT_CREATED"
    FROM DATE_SERIES ds
    LEFT JOIN DAILY_COUNTS dc
        ON ds."DATE" = dc."DATE"
),

/* 5. Compute cumulative totals */
CUMULATIVE AS (
    SELECT
        "DATE",
        SUM("EXT_CREATED")      OVER (ORDER BY "DATE"
                                      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
                                        AS "CUM_EXTERNAL_CREATIONS",
        SUM("CONTRACT_CREATED") OVER (ORDER BY "DATE"
                                      ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
                                        AS "CUM_CONTRACT_CREATIONS"
    FROM FULL_DAILY
)

SELECT
    "DATE",
    "CUM_EXTERNAL_CREATIONS",
    "CUM_CONTRACT_CREATIONS"
FROM CUMULATIVE
ORDER BY "DATE";
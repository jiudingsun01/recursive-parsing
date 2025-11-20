WITH all_creates AS (   -- collect every contract-creation trace from both chains
    SELECT 
        TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp" / 1000000)) AS "CREATED_DATE",
        "trace_address"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "trace_type" = 'create'

    UNION ALL

    SELECT 
        TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp" / 1000000)) AS "CREATED_DATE",
        "trace_address"
    FROM CRYPTO.CRYPTO_ETHEREUM_CLASSIC.TRACES
    WHERE "trace_type" = 'create'
),

daily_counts AS (        -- count creations per day by creator category
    SELECT
        "CREATED_DATE",
        SUM(CASE WHEN "trace_address" IS NULL THEN 1 ELSE 0 END)  AS "EXT_CNT",   -- created by external (EOA)
        SUM(CASE WHEN "trace_address" IS NOT NULL THEN 1 ELSE 0 END) AS "CNTR_CNT" -- created by a contract
    FROM all_creates
    GROUP BY "CREATED_DATE"
),

calendar AS (            -- generate one row for every date in the range
    SELECT "CAL_DATE"
    FROM (
        SELECT DATEADD(day, SEQ4(), '2017-01-01') AS "CAL_DATE"
        FROM TABLE(GENERATOR(ROWCOUNT => 2000))          -- 2000 > 1826 needed
    )
    WHERE "CAL_DATE" <= '2021-12-31'
),

series AS (              -- align counts with calendar, fill missing with 0
    SELECT
        c."CAL_DATE"                                          AS "DATE",
        COALESCE(d."EXT_CNT", 0)                              AS "NEW_EXTERNAL",
        COALESCE(d."CNTR_CNT", 0)                             AS "NEW_CONTRACT"
    FROM calendar c
    LEFT JOIN daily_counts d
           ON c."CAL_DATE" = d."CREATED_DATE"
)

SELECT
    "DATE",
    SUM("NEW_EXTERNAL") OVER (ORDER BY "DATE" ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
        AS "CUMULATIVE_EXTERNAL_CREATIONS",
    SUM("NEW_CONTRACT") OVER (ORDER BY "DATE" ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW)
        AS "CUMULATIVE_CONTRACT_CREATIONS"
FROM series
ORDER BY "DATE";
WITH
-- ------------------------------------------------------------------
-- 1. CONSTANTS
-- ------------------------------------------------------------------
params AS (
    SELECT 
        1483228800000000::NUMBER AS "cutoff_ts"   -- 2017-01-01 00:00:00 (µs)
),

-- ------------------------------------------------------------------
-- 2. TRACES BEFORE CUTOFF – EXCLUDE DELEGATECALL / CALLCODE / STATICCALL
-- ------------------------------------------------------------------
"traces_filtered" AS (
    SELECT 
        "block_timestamp",
        "block_number",
        "trace_type",
        "call_type",
        "status",
        "from_address",
        "to_address",
        "value",
        "gas_used"
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRACES  , params
    WHERE "block_timestamp" < (SELECT "cutoff_ts" FROM params)
      AND ("call_type" IS NULL 
           OR UPPER("call_type") NOT IN ('DELEGATECALL','CALLCODE','STATICCALL'))
),

-- ------------------------------------------------------------------
-- 3. ADDRESS LIST (ANY ACTIVITY IN TRACES / TOKEN TRANSFERS / TXS)
-- ------------------------------------------------------------------
"addresses" AS (
    SELECT DISTINCT addr AS "address" FROM (
        SELECT "from_address"  AS addr FROM "traces_filtered" WHERE "from_address" IS NOT NULL
        UNION 
        SELECT "to_address"    AS addr FROM "traces_filtered" WHERE "to_address"   IS NOT NULL
        UNION 
        SELECT "from_address"  AS addr FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TOKEN_TRANSFERS , params 
               WHERE "block_timestamp" < (SELECT "cutoff_ts" FROM params)
        UNION 
        SELECT "to_address"    AS addr FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TOKEN_TRANSFERS , params
               WHERE "block_timestamp" < (SELECT "cutoff_ts" FROM params)
        UNION
        SELECT "from_address"  AS addr FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRANSACTIONS  , params
               WHERE "block_timestamp" < (SELECT "cutoff_ts" FROM params)
    )
),

-- ------------------------------------------------------------------
-- 4. INCOMING TRACE STATISTICS
-- ------------------------------------------------------------------
"in_stats" AS (
    SELECT 
        "to_address" AS "address",
        COUNT(*)                              AS "in_trace_count",
        COUNT(DISTINCT "from_address")        AS "in_addr_count",
        COUNT_IF("value" > 0)                 AS "in_transfer_count",
        AVG(CASE WHEN "value" > 0 THEN "value"/1e18 END)  AS "in_avg_amount",
        AVG(CASE WHEN "trace_type" = 'call' AND "gas_used" IS NOT NULL THEN "gas_used" END)       AS "avg_gas_used",
        STDDEV_SAMP(CASE WHEN "trace_type" = 'call' AND "gas_used" IS NOT NULL THEN "gas_used" END) AS "std_gas_used",
        SUM("value")                          AS "sum_in_value"
    FROM "traces_filtered"
    WHERE "to_address" IS NOT NULL
    GROUP BY "to_address"
),

-- ------------------------------------------------------------------
-- 5. OUTGOING TRACE STATISTICS
-- ------------------------------------------------------------------
"out_stats" AS (
    SELECT 
        "from_address" AS "address",
        COUNT(*)                              AS "out_trace_count",
        COUNT(DISTINCT "to_address")          AS "out_addr_count",
        COUNT_IF("value" > 0)                 AS "out_transfer_count",
        AVG(CASE WHEN "value" > 0 THEN "value"/1e18 END)  AS "out_avg_amount",
        SUM("value")                          AS "sum_out_value"
    FROM "traces_filtered"
    WHERE "from_address" IS NOT NULL
    GROUP BY "from_address"
),

-- ------------------------------------------------------------------
-- 6. HOURLY ACTIVITY CONSISTENCY & ACTIVE DAYS
-- ------------------------------------------------------------------
"activity_hour_day" AS (
    SELECT 
        addr AS "address",
        COUNT(*)            AS "total_events",
        COUNT(DISTINCT DATE_TRUNC('day', TO_TIMESTAMP_LTZ(ts/1e6))) AS "active_days",
        SQRT( POWER(SUM(COS(2*PI()*hr/24)),2) + POWER(SUM(SIN(2*PI()*hr/24)),2) ) / COUNT(*)      AS "R_active_hour"
    FROM (
        SELECT 
            "from_address"   AS addr,
            "block_timestamp" AS ts,
            EXTRACT(hour FROM TO_TIMESTAMP_LTZ("block_timestamp"/1e6)) AS hr
        FROM "traces_filtered" WHERE "from_address" IS NOT NULL
        UNION ALL
        SELECT 
            "to_address"     AS addr,
            "block_timestamp" AS ts,
            EXTRACT(hour FROM TO_TIMESTAMP_LTZ("block_timestamp"/1e6)) AS hr
        FROM "traces_filtered" WHERE "to_address" IS NOT NULL
    )
    GROUP BY addr
    HAVING COUNT(*) > 24   -- only addresses with >24 activities
),

-- ------------------------------------------------------------------
-- 7. TOKEN TRANSFER STATS
-- ------------------------------------------------------------------
"token_in_stats" AS (
    SELECT 
        "to_address"                        AS "address",
        COUNT(*)                            AS "token_in_tnx",
        COUNT(DISTINCT "token_address")     AS "token_in_type",
        COUNT(DISTINCT "from_address")      AS "token_from_addr"
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TOKEN_TRANSFERS , params
    WHERE "block_timestamp" < (SELECT "cutoff_ts" FROM params)
    GROUP BY "to_address"
),
"token_out_stats" AS (
    SELECT 
        "from_address"                      AS "address",
        COUNT(*)                            AS "token_out_tnx",
        COUNT(DISTINCT "token_address")     AS "token_out_type",
        COUNT(DISTINCT "to_address")        AS "token_to_addr"
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TOKEN_TRANSFERS , params
    WHERE "block_timestamp" < (SELECT "cutoff_ts" FROM params)
    GROUP BY "from_address"
),

-- ------------------------------------------------------------------
-- 8. MINING REWARDS
-- ------------------------------------------------------------------
"rewards" AS (
    SELECT 
        "to_address"            AS "address",
        SUM("value")/1e18       AS "reward_amount"
    FROM "traces_filtered"
    WHERE "trace_type" = 'reward'
    GROUP BY "to_address"
),

-- ------------------------------------------------------------------
-- 9. CONTRACT CREATION COUNTS
-- ------------------------------------------------------------------
"creates" AS (
    SELECT 
        "from_address"          AS "address",
        COUNT(*)                AS "contract_create_count"
    FROM "traces_filtered"
    WHERE "trace_type" = 'create'
      AND "from_address" IS NOT NULL
    GROUP BY "from_address"
),

-- ------------------------------------------------------------------
-- 10. BYTECODE SIZE FOR CONTRACTS CREATED
-- ------------------------------------------------------------------
"bytecode_sizes" AS (
    SELECT 
        tc."from_address"                    AS "address",
        AVG(LENGTH(c."bytecode"))/2::NUMBER  AS "bytecode_size"
    FROM "traces_filtered"   tc
    JOIN ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.CONTRACTS c
          ON LOWER(c."address") = LOWER(tc."to_address")
    WHERE tc."trace_type" = 'create'
      AND tc."block_timestamp" < (SELECT "cutoff_ts" FROM params)
    GROUP BY tc."from_address"
),

-- ------------------------------------------------------------------
-- 11. FAILED TRANSACTION COUNTS (top-level trace failures)
-- ------------------------------------------------------------------
"failures" AS (
    SELECT 
        "from_address" AS "address",
        COUNT(*)       AS "failure_count"
    FROM "traces_filtered"
    WHERE "status" = 0
      AND "from_address" IS NOT NULL
    GROUP BY "from_address"
),

-- ------------------------------------------------------------------
-- 12. TRANSACTION FEES (SUCCESSFUL ONLY)
-- ------------------------------------------------------------------
"fees" AS (
    SELECT 
        "from_address"               AS "address",
        SUM("gas_price" * "receipt_gas_used") AS "total_fee"
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRANSACTIONS , params
    WHERE "block_timestamp" < (SELECT "cutoff_ts" FROM params)
      AND "receipt_status" = 1
      AND "from_address"   IS NOT NULL
    GROUP BY "from_address"
)

-- ------------------------------------------------------------------
-- 13. FINAL SELECT
-- ------------------------------------------------------------------
SELECT
    a."address",

    /* ------------ Balance ------------- */
    ROUND( 
        COALESCE(ins."sum_in_value",0) 
      - COALESCE(outs."sum_out_value",0) 
      - COALESCE(f."total_fee",0)
      , 4
    ) / 1e18                                AS "balance",

    /* Activity metrics */
    act."R_active_hour",
    act."active_days",

    /* Incoming trace stats */
    COALESCE(ins."in_trace_count",0)        AS "in_trace_count",
    COALESCE(ins."in_addr_count",0)         AS "in_addr_count",
    COALESCE(ins."in_transfer_count",0)     AS "in_transfer_count",
    ROUND(COALESCE(ins."in_avg_amount",0),4) AS "in_avg_amount",
    ins."avg_gas_used",
    ins."std_gas_used",

    /* Outgoing trace stats */
    COALESCE(outs."out_trace_count",0)      AS "out_trace_count",
    COALESCE(outs."out_addr_count",0)       AS "out_addr_count",
    COALESCE(outs."out_transfer_count",0)   AS "out_transfer_count",
    ROUND(COALESCE(outs."out_avg_amount",0),4) AS "out_avg_amount",

    /* Token stats */
    COALESCE(ti."token_in_tnx",0)           AS "token_in_tnx",
    COALESCE(ti."token_in_type",0)          AS "token_in_type",
    COALESCE(ti."token_from_addr",0)        AS "token_from_addr",
    COALESCE(too."token_out_tnx",0)         AS "token_out_tnx",
    COALESCE(too."token_out_type",0)        AS "token_out_type",
    COALESCE(too."token_to_addr",0)         AS "token_to_addr",

    /* Rewards & Contracts */
    COALESCE(r."reward_amount",0)           AS "reward_amount",
    COALESCE(cc."contract_create_count",0)  AS "contract_create_count",

    /* Failures & Bytecode */
    COALESCE(fl."failure_count",0)          AS "failure_count",
    COALESCE(bs."bytecode_size",0)          AS "bytecode_size"

FROM "addresses" a
LEFT JOIN "in_stats"        ins ON ins."address" = a."address"
LEFT JOIN "out_stats"       outs ON outs."address" = a."address"
LEFT JOIN "activity_hour_day" act ON act."address" = a."address"
LEFT JOIN "token_in_stats"  ti  ON ti."address"  = a."address"
LEFT JOIN "token_out_stats" too ON too."address" = a."address"
LEFT JOIN "rewards"         r   ON r."address"   = a."address"
LEFT JOIN "creates"         cc  ON cc."address"  = a."address"
LEFT JOIN "failures"        fl  ON fl."address"  = a."address"
LEFT JOIN "bytecode_sizes"  bs  ON bs."address"  = a."address"
LEFT JOIN "fees"            f   ON f."address"   = a."address"

-- Exclude addresses with absolutely no trace/tx activity (should be none due to address source)
;
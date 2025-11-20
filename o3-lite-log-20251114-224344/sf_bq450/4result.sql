WITH
/* ----------------------------------------------------------------------
   1. Constants
---------------------------------------------------------------------- */
cutoff_ts AS (
    /* 2017-01-01 00:00:00 UTC in micro-seconds */
    SELECT 1483228800000000::NUMBER AS ts_lim
),

/* ----------------------------------------------------------------------
   2. Base transactions (on–chain, before 2017-01-01, only successful)
---------------------------------------------------------------------- */
tx AS (
    SELECT
        "block_timestamp",
        "from_address",
        "to_address",
        "value",
        "gas_price",
        "receipt_gas_used",
        "hash"
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRANSACTIONS t
    JOIN cutoff_ts c
      ON t."block_timestamp" < c.ts_lim
    WHERE t."receipt_status" = 1          -- successful only
),

/* ----------------------------------------------------------------------
   3. ETH IN / OUT, FEES, COUNTS, AMOUNTS (per address from TRANSACTIONS)
---------------------------------------------------------------------- */
tx_out AS (
    SELECT
        "from_address"                         AS address,
        COUNT(*)                               AS out_trace_count,
        COUNT(DISTINCT "to_address")           AS out_addr_count,
        SUM(CASE WHEN "value" <> 0 THEN 1 END) AS out_transfer_count,
        AVG(CASE WHEN "value" <> 0 THEN "value"/1e18 END) AS out_avg_amount,
        SUM("value")                           AS out_value_wei,
        SUM("receipt_gas_used" * "gas_price")  AS fee_wei
    FROM tx
    WHERE "from_address" IS NOT NULL
    GROUP BY "from_address"
),

tx_in AS (
    SELECT
        "to_address"                           AS address,
        COUNT(*)                               AS in_trace_count,
        COUNT(DISTINCT "from_address")         AS in_addr_count,
        SUM(CASE WHEN "value" <> 0 THEN 1 END) AS in_transfer_count,
        AVG(CASE WHEN "value" <> 0 THEN "value"/1e18 END) AS in_avg_amount,
        SUM("value")                           AS in_value_wei
    FROM tx
    WHERE "to_address" IS NOT NULL
    GROUP BY "to_address"
),

/* ----------------------------------------------------------------------
   4. Activity (per transaction, both directions) for R_active_hour & active_days
---------------------------------------------------------------------- */
activity AS (
    SELECT
        addr                                                             AS address,
        COUNT(*)                                                         AS activity_cnt,
        COUNT(DISTINCT DATE_TRUNC('day', TO_TIMESTAMP_LTZ(ts/1e6)))      AS active_days,
        SUM(COS(2 * PI() * HOUR(TO_TIMESTAMP_LTZ(ts/1e6)) / 24))         AS sum_cos,
        SUM(SIN(2 * PI() * HOUR(TO_TIMESTAMP_LTZ(ts/1e6)) / 24))         AS sum_sin
    FROM (
        SELECT "block_timestamp" AS ts, "from_address" AS addr
        FROM tx
        WHERE "from_address" IS NOT NULL
        UNION ALL
        SELECT "block_timestamp" AS ts, "to_address" AS addr
        FROM tx
        WHERE "to_address" IS NOT NULL
    )
    GROUP BY addr
),

/* ----------------------------------------------------------------------
   5. Gas statistics for incoming CALL traces (exclude delegatecall/callcode/staticcall)
---------------------------------------------------------------------- */
call_in AS (
    SELECT
        "to_address"                           AS address,
        AVG("gas_used")                        AS avg_gas_used,
        STDDEV_POP("gas_used")                 AS std_gas_used
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRACES tr
    JOIN cutoff_ts c
      ON tr."block_timestamp" < c.ts_lim
    WHERE tr."trace_type" = 'call'
      AND (tr."call_type" IS NULL OR tr."call_type" = 'call')
      AND tr."status" = 1
      AND tr."to_address" IS NOT NULL
    GROUP BY "to_address"
),

/* ----------------------------------------------------------------------
   6. Token transfers in / out (ERC20 & ERC721)
---------------------------------------------------------------------- */
tok_tf AS (
    SELECT
        *
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TOKEN_TRANSFERS tf
    JOIN cutoff_ts c
      ON tf."block_timestamp" < c.ts_lim
),

token_in AS (
    SELECT
        "to_address"                            AS address,
        COUNT(*)                                AS token_in_tnx,
        COUNT(DISTINCT "token_address")         AS token_in_type,
        COUNT(DISTINCT "from_address")          AS token_from_addr
    FROM tok_tf
    GROUP BY "to_address"
),

token_out AS (
    SELECT
        "from_address"                          AS address,
        COUNT(*)                                AS token_out_tnx,
        COUNT(DISTINCT "token_address")         AS token_out_type,
        COUNT(DISTINCT "to_address")            AS token_to_addr
    FROM tok_tf
    GROUP BY "from_address"
),

/* ----------------------------------------------------------------------
   7. Mining rewards
---------------------------------------------------------------------- */
rewards AS (
    SELECT
        "to_address"        AS address,
        SUM("value") / 1e18 AS reward_amount
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRACES tr
    JOIN cutoff_ts c
      ON tr."block_timestamp" < c.ts_lim
    WHERE tr."trace_type" = 'reward'
      AND tr."to_address" IS NOT NULL
    GROUP BY "to_address"
),

/* ----------------------------------------------------------------------
   8. Contract creations & bytecode size
---------------------------------------------------------------------- */
contract_creations AS (
    SELECT
        tr."from_address"                 AS address,
        COUNT(*)                          AS contract_create_count
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRACES tr
    JOIN cutoff_ts c
      ON tr."block_timestamp" < c.ts_lim
    WHERE tr."trace_type" = 'create'
      AND tr."from_address" IS NOT NULL
    GROUP BY tr."from_address"
),

bytecode_sizes AS (
    /* link contract to creator via transaction.receipt_contract_address */
    SELECT
        tx."from_address"                                AS address,
        MAX(LENGTH(ct."bytecode"))                       AS bytecode_size
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.CONTRACTS ct
    JOIN ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRANSACTIONS tx
      ON tx."receipt_contract_address" = ct."address"
    JOIN cutoff_ts c
      ON ct."block_timestamp" < c.ts_lim
    GROUP BY tx."from_address"
),

/* ----------------------------------------------------------------------
   9. Failed (reverted) transactions
---------------------------------------------------------------------- */
failures AS (
    SELECT
        "from_address"               AS address,
        COUNT(*)                     AS failure_count
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRANSACTIONS tx
    JOIN cutoff_ts c
      ON tx."block_timestamp" < c.ts_lim
    WHERE tx."receipt_status" = 0
      AND tx."from_address" IS NOT NULL
    GROUP BY "from_address"
),

/* ----------------------------------------------------------------------
   10. Assemble all addresses active before cutoff
---------------------------------------------------------------------- */
all_addrs AS (
    SELECT address FROM tx_out
    UNION
    SELECT address FROM tx_in
    UNION
    SELECT address FROM rewards
    UNION
    SELECT address FROM contract_creations
    UNION
    SELECT address FROM token_in
    UNION
    SELECT address FROM token_out
    UNION
    SELECT address FROM failures
)

/* ----------------------------------------------------------------------
   11. Final Select with left joins to all aggregates
---------------------------------------------------------------------- */
SELECT
    a.address,

    /* Balance */
    ROUND( (COALESCE(i.in_value_wei,0) - COALESCE(o.out_value_wei,0) - COALESCE(o.fee_wei,0)) / 1e18 , 4) AS balance,

    /* Activity metrics */
    CASE WHEN act.activity_cnt > 24
         THEN ROUND( SQRT( POWER(act.sum_cos,2) + POWER(act.sum_sin,2) ) / act.activity_cnt , 4)
         ELSE NULL
    END                                         AS R_active_hour,
    COALESCE(act.active_days,0)                 AS active_days,

    /* Incoming transaction metrics */
    COALESCE(i.in_trace_count,0)                AS in_trace_count,
    COALESCE(i.in_addr_count,0)                 AS in_addr_count,
    COALESCE(i.in_transfer_count,0)             AS in_transfer_count,
    ROUND(COALESCE(i.in_avg_amount,0),4)        AS in_avg_amount,
    ROUND(COALESCE(ci.avg_gas_used,0),4)        AS avg_gas_used,
    ROUND(COALESCE(ci.std_gas_used,0),4)        AS std_gas_used,

    /* Outgoing transaction metrics */
    COALESCE(o.out_trace_count,0)               AS out_trace_count,
    COALESCE(o.out_addr_count,0)                AS out_addr_count,
    COALESCE(o.out_transfer_count,0)            AS out_transfer_count,
    ROUND(COALESCE(o.out_avg_amount/1e18,0),4)  AS out_avg_amount,

    /* Token transfers */
    COALESCE(ti.token_in_tnx,0)                 AS token_in_tnx,
    COALESCE(ti.token_in_type,0)                AS token_in_type,
    COALESCE(ti.token_from_addr,0)              AS token_from_addr,
    COALESCE(tof.token_out_tnx,0)               AS token_out_tnx,
    COALESCE(tof.token_out_type,0)              AS token_out_type,
    COALESCE(tof.token_to_addr,0)               AS token_to_addr,

    /* Rewards & contracts */
    ROUND(COALESCE(r.reward_amount,0),4)        AS reward_amount,
    COALESCE(cc.contract_create_count,0)        AS contract_create_count,
    COALESCE(f.failure_count,0)                 AS failure_count,
    COALESCE(bc.bytecode_size,0)                AS bytecode_size

FROM all_addrs a
LEFT JOIN tx_in  i   ON a.address = i.address
LEFT JOIN tx_out o   ON a.address = o.address
LEFT JOIN activity act ON a.address = act.address
LEFT JOIN call_in ci ON a.address = ci.address
LEFT JOIN token_in ti ON a.address = ti.address
LEFT JOIN token_out tof ON a.address = tof.address
LEFT JOIN rewards r  ON a.address = r.address
LEFT JOIN contract_creations cc ON a.address = cc.address
LEFT JOIN failures f ON a.address = f.address
LEFT JOIN bytecode_sizes bc ON a.address = bc.address
ORDER BY balance DESC;
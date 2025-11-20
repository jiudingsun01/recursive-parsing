WITH
/* ----------------------------------------------------------------------
   1. Constant for the micro-second epoch of 2017-01-01 00:00:00 UTC
------------------------------------------------------------------------ */
params              AS (
    SELECT 
        1483228800000000::NUMBER AS cutoff_ts , 
        1e18::FLOAT              AS eth_factor
),

/* ----------------------------------------------------------------------
   2. Filtered successful CALL traces (exclude delegatecall/callcode/staticcall)
------------------------------------------------------------------------ */
traces_call AS (
    SELECT
        t."from_address",
        t."to_address",
        t."value",
        t."gas_used",
        t."block_timestamp"
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES" t
    JOIN params p
      ON t."block_timestamp" < p.cutoff_ts
    WHERE t."trace_type" = 'call'
      AND t."status" = 1
      AND (t."call_type" IS NULL 
           OR t."call_type" NOT IN ('delegatecall','callcode','staticcall'))
),

/* ----------------------------------------------------------------------
   3. INCOMING trace statistics (ETH)
------------------------------------------------------------------------ */
trace_in_agg AS (
    SELECT
        t."to_address"                             AS addr,
        COUNT(*)                                   AS in_trace_count,
        COUNT(DISTINCT t."from_address")           AS in_addr_count,
        SUM(CASE WHEN t."value" > 0 THEN 1 END)    AS in_transfer_count,
        AVG(t."value")                             AS in_avg_amount_raw,
        AVG(t."gas_used")                          AS avg_gas_used,
        STDDEV_SAMP(t."gas_used")                  AS std_gas_used,
        SUM(t."value")                             AS in_sum_value
    FROM traces_call t
    WHERE t."to_address" IS NOT NULL
    GROUP BY t."to_address"
),

/* ----------------------------------------------------------------------
   4. OUTGOING trace statistics (ETH)
------------------------------------------------------------------------ */
trace_out_agg AS (
    SELECT
        t."from_address"                           AS addr,
        COUNT(*)                                   AS out_trace_count,
        COUNT(DISTINCT t."to_address")             AS out_addr_count,
        SUM(CASE WHEN t."value" > 0 THEN 1 END)    AS out_transfer_count,
        AVG(t."value")                             AS out_avg_amount_raw,
        SUM(t."value")                             AS out_sum_value
    FROM traces_call t
    GROUP BY t."from_address"
),

/* ----------------------------------------------------------------------
   5. Hourly activity & active days
------------------------------------------------------------------------ */
hourly_activity AS (
    SELECT
        x.addr,
        COUNT(*)                                   AS act_cnt,
        COUNT(DISTINCT FLOOR(x."block_timestamp"/86400000000)) AS active_days,
        SUM(COS(2*PI()*x.hr/24))                   AS sum_cos,
        SUM(SIN(2*PI()*x.hr/24))                   AS sum_sin
    FROM (
        SELECT 
            t."from_address"                       AS addr,
            MOD(FLOOR(t."block_timestamp"/3600000000),24) AS hr,
            t."block_timestamp"
        FROM traces_call t
        UNION ALL
        SELECT 
            t."to_address"                         AS addr,
            MOD(FLOOR(t."block_timestamp"/3600000000),24) AS hr,
            t."block_timestamp"
        FROM traces_call t
        WHERE t."to_address" IS NOT NULL
    ) x
    GROUP BY x.addr
),

/* ----------------------------------------------------------------------
   6. ERC-20 token transfer statistics
------------------------------------------------------------------------ */
token_in_agg AS (
    SELECT
        tt."to_address"                            AS addr,
        COUNT(*)                                   AS token_in_tnx,
        COUNT(DISTINCT tt."token_address")         AS token_in_type,
        COUNT(DISTINCT tt."from_address")          AS token_from_addr
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TOKEN_TRANSFERS" tt
    JOIN params p
      ON tt."block_timestamp" < p.cutoff_ts
    GROUP BY tt."to_address"
),
token_out_agg AS (
    SELECT
        tt."from_address"                          AS addr,
        COUNT(*)                                   AS token_out_tnx,
        COUNT(DISTINCT tt."token_address")         AS token_out_type,
        COUNT(DISTINCT tt."to_address")            AS token_to_addr
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TOKEN_TRANSFERS" tt
    JOIN params p
      ON tt."block_timestamp" < p.cutoff_ts
    GROUP BY tt."from_address"
),

/* ----------------------------------------------------------------------
   7. Mining rewards
------------------------------------------------------------------------ */
rewards_agg AS (
    SELECT
        tr."to_address"                            AS addr,
        SUM(tr."value")                            AS reward_raw
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES" tr
    JOIN params p
      ON tr."block_timestamp" < p.cutoff_ts
    WHERE tr."trace_type" = 'reward'
    GROUP BY tr."to_address"
),

/* ----------------------------------------------------------------------
   8. Contract creations
------------------------------------------------------------------------ */
contracts_created AS (
    SELECT
        tr."from_address"                          AS addr,
        COUNT(*)                                   AS contract_create_count
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES" tr
    JOIN params p
      ON tr."block_timestamp" < p.cutoff_ts
    WHERE tr."trace_type" = 'create'
    GROUP BY tr."from_address"
),

/* ----------------------------------------------------------------------
   9. Transaction fees (successful) and failures
------------------------------------------------------------------------ */
tx_success_out AS (
    SELECT
        tx."from_address"                          AS addr,
        SUM(tx."receipt_gas_used" * tx."gas_price") AS total_fee
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRANSACTIONS" tx
    JOIN params p
      ON tx."block_timestamp" < p.cutoff_ts
    WHERE tx."receipt_status" = 1
    GROUP BY tx."from_address"
),
tx_failures AS (
    SELECT
        tx."from_address"                          AS addr,
        COUNT(*)                                   AS failure_count
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRANSACTIONS" tx
    JOIN params p
      ON tx."block_timestamp" < p.cutoff_ts
    WHERE tx."receipt_status" = 0
    GROUP BY tx."from_address"
),

/* ----------------------------------------------------------------------
   10. Byte-code sizes
------------------------------------------------------------------------ */
bytecode_sizes AS (
    SELECT
        c."address"                                AS addr,
        LENGTH(c."bytecode")/2                     AS bytecode_size
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."CONTRACTS" c
    JOIN params p
      ON c."block_timestamp" < p.cutoff_ts
),

/* ----------------------------------------------------------------------
   11. Union of all addresses with any activity
------------------------------------------------------------------------ */
all_addrs AS (
    SELECT addr FROM trace_in_agg
    UNION
    SELECT addr FROM trace_out_agg
    UNION
    SELECT addr FROM token_in_agg
    UNION
    SELECT addr FROM token_out_agg
    UNION
    SELECT addr FROM rewards_agg
    UNION
    SELECT addr FROM contracts_created
    UNION
    SELECT addr FROM tx_failures
    UNION
    SELECT addr FROM bytecode_sizes
)

/* ----------------------------------------------------------------------
   12. Final report
------------------------------------------------------------------------ */
SELECT
    a.addr                                                         AS "address",

    /* Net balance in ETH (wei to ether) */
    ROUND(
          COALESCE(ti.in_sum_value ,0) / p.eth_factor
        - COALESCE(toa.out_sum_value,0) / p.eth_factor
        - COALESCE(fee.total_fee      ,0) / p.eth_factor
    , 4)                                                           AS "balance",

    /* Hourly activity consistency */
    CASE 
        WHEN ha.act_cnt > 24 
            THEN ROUND( SQRT(POWER(ha.sum_cos,2)+POWER(ha.sum_sin,2)) / ha.act_cnt , 4)
        ELSE NULL
    END                                                            AS "R_active_hour",
    COALESCE(ha.active_days,0)                                     AS "active_days",

    /* Incoming ETH metrics */
    COALESCE(ti.in_trace_count,0)                                  AS "in_trace_count",
    COALESCE(ti.in_addr_count,0)                                   AS "in_addr_count",
    COALESCE(ti.in_transfer_count,0)                               AS "in_transfer_count",
    ROUND(COALESCE(ti.in_avg_amount_raw,0)/p.eth_factor ,4)        AS "in_avg_amount",
    ROUND(COALESCE(ti.avg_gas_used,0),4)                           AS "avg_gas_used",
    ROUND(COALESCE(ti.std_gas_used,0),4)                           AS "std_gas_used",

    /* Outgoing ETH metrics */
    COALESCE(toa.out_trace_count,0)                                AS "out_trace_count",
    COALESCE(toa.out_addr_count,0)                                 AS "out_addr_count",
    COALESCE(toa.out_transfer_count,0)                             AS "out_transfer_count",
    ROUND(COALESCE(toa.out_avg_amount_raw,0)/p.eth_factor ,4)      AS "out_avg_amount",

    /* Token metrics */
    COALESCE(tki.token_in_tnx,0)                                   AS "token_in_tnx",
    COALESCE(tki.token_in_type,0)                                  AS "token_in_type",
    COALESCE(tki.token_from_addr,0)                                AS "token_from_addr",
    COALESCE(tko.token_out_tnx,0)                                  AS "token_out_tnx",
    COALESCE(tko.token_out_type,0)                                 AS "token_out_type",
    COALESCE(tko.token_to_addr,0)                                  AS "token_to_addr",

    /* Mining rewards & contracts */
    ROUND(COALESCE(rw.reward_raw,0)/p.eth_factor ,4)               AS "reward_amount",
    COALESCE(cc.contract_create_count,0)                           AS "contract_create_count",

    /* Failures & byte-code */
    COALESCE(tf.failure_count,0)                                   AS "failure_count",
    COALESCE(bc.bytecode_size,0)                                   AS "bytecode_size"

FROM all_addrs                        a
LEFT JOIN trace_in_agg                ti   ON a.addr = ti.addr
LEFT JOIN trace_out_agg               toa  ON a.addr = toa.addr
LEFT JOIN hourly_activity             ha   ON a.addr = ha.addr
LEFT JOIN token_in_agg                tki  ON a.addr = tki.addr
LEFT JOIN token_out_agg               tko  ON a.addr = tko.addr
LEFT JOIN rewards_agg                 rw   ON a.addr = rw.addr
LEFT JOIN contracts_created           cc   ON a.addr = cc.addr
LEFT JOIN tx_failures                 tf   ON a.addr = tf.addr
LEFT JOIN tx_success_out              fee  ON a.addr = fee.addr
LEFT JOIN bytecode_sizes              bc   ON a.addr = bc.addr
CROSS JOIN params                     p
;
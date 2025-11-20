/*==============================================================*/
/*  Ethereum Address Report – activity before 2017-01-01        */
/*  (Snowflake SQL)                                             */
/*==============================================================*/
WITH
/*----- 1. CUT-OFF TIMESTAMP -----------------------------------*/
params AS (
    SELECT 1483228800000000::NUMBER AS ts_cutoff              -- μs
),

/*----- 2. CORE SUCCESSFUL ETH TRANSFER CALL TRACES ------------*/
trace_core AS (
    SELECT
        "block_timestamp",
        "from_address",
        "to_address",
        CAST("value"     AS FLOAT)           AS value_wei,
        CAST("gas_used"  AS FLOAT)           AS gas_used
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES" t
    JOIN params p  ON t."block_timestamp" < p.ts_cutoff
    WHERE t."trace_type" = 'call'
      AND t."status"     = 1
      AND (t."call_type" IS NULL
           OR t."call_type" NOT IN ('delegatecall','callcode','staticcall'))
),

/*----- 3. INCOMING & OUTGOING TRACE METRICS -------------------*/
in_traces AS (
    SELECT
        "to_address"                            AS address,
        COUNT(*)                                AS in_trace_count,
        COUNT(DISTINCT "from_address")          AS in_addr_count,
        SUM( IFF(value_wei <> 0, 1, 0) )        AS in_transfer_count,
        AVG( IFF(value_wei <> 0, value_wei, NULL) )/1e18  AS in_avg_amount,
        AVG(gas_used)                           AS avg_gas_used,
        STDDEV_SAMP(gas_used)                   AS std_gas_used,
        SUM(value_wei)                          AS in_value_wei
    FROM trace_core
    GROUP BY "to_address"
),
out_traces AS (
    SELECT
        "from_address"                          AS address,
        COUNT(*)                                AS out_trace_count,
        COUNT(DISTINCT "to_address")            AS out_addr_count,
        SUM( IFF(value_wei <> 0, 1, 0) )        AS out_transfer_count,
        AVG( IFF(value_wei <> 0, value_wei, NULL) )/1e18 AS out_avg_amount,
        SUM(value_wei)                          AS out_value_wei
    FROM trace_core
    GROUP BY "from_address"
),

/*----- 4. TRANSACTION FEES (SUCCESSFUL TX ONLY) ---------------*/
tx_fees AS (
    SELECT
        "from_address"                          AS address,
        SUM( CAST("receipt_gas_used" AS FLOAT)
           * CAST("gas_price"        AS FLOAT) )  AS fee_wei
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRANSACTIONS" tx
    JOIN params p  ON tx."block_timestamp" < p.ts_cutoff
    WHERE tx."receipt_status" = 1
      AND tx."from_address" IS NOT NULL
    GROUP BY "from_address"
),

/*----- 5. MINING REWARDS --------------------------------------*/
reward_agg AS (
    SELECT
        "to_address"                            AS address,
        SUM( CAST("value" AS FLOAT) )/1e18      AS reward_amount
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES" r
    JOIN params p ON r."block_timestamp" < p.ts_cutoff
    WHERE r."trace_type" = 'reward'
    GROUP BY "to_address"
),

/*----- 6. CONTRACT CREATION & BYTECODE SIZE -------------------*/
contract_create AS (
    SELECT
        "from_address"                          AS address,
        COUNT(*)                                AS contract_create_count
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES" c
    JOIN params p ON c."block_timestamp" < p.ts_cutoff
    WHERE c."trace_type" = 'create'
      AND c."from_address" IS NOT NULL
    GROUP BY "from_address"
),
bytecode_size AS (
    SELECT
        tr."from_address"                       AS address,
        AVG( (LENGTH(co."bytecode")-2)/2 )      AS bytecode_size
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES"    tr
    JOIN ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."CONTRACTS" co
      ON co."address" = tr."to_address"
    JOIN params p ON tr."block_timestamp" < p.ts_cutoff
    WHERE tr."trace_type" = 'create'
    GROUP BY tr."from_address"
),

/*----- 7. FAILED TRACES ---------------------------------------*/
failures AS (
    SELECT
        "from_address"                          AS address,
        COUNT(*)                                AS failure_count
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES" f
    JOIN params p ON f."block_timestamp" < p.ts_cutoff
    WHERE f."status" = 0
      AND f."from_address" IS NOT NULL
    GROUP BY "from_address"
),

/*----- 8. ERC-20 TOKEN TRANSFERS ------------------------------*/
token_in AS (
    SELECT
        "to_address"                            AS address,
        COUNT(*)                                AS token_in_tnx,
        COUNT(DISTINCT "token_address")         AS token_in_type,
        COUNT(DISTINCT "from_address")          AS token_from_addr
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TOKEN_TRANSFERS" tin
    JOIN params p ON tin."block_timestamp" < p.ts_cutoff
    GROUP BY "to_address"
),
token_out AS (
    SELECT
        "from_address"                          AS address,
        COUNT(*)                                AS token_out_tnx,
        COUNT(DISTINCT "token_address")         AS token_out_type,
        COUNT(DISTINCT "to_address")            AS token_to_addr
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TOKEN_TRANSFERS" tout
    JOIN params p ON tout."block_timestamp" < p.ts_cutoff
    GROUP BY "from_address"
),

/*----- 9. ACTIVITY ANALYSIS -----------------------------------*/
activity_union AS (
    SELECT "from_address" AS address, "block_timestamp"
      FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES"
    UNION ALL
    SELECT "to_address"   AS address, "block_timestamp"
      FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES"
),
activity AS (
    SELECT address, "block_timestamp"
    FROM activity_union au
    JOIN params p ON au."block_timestamp" < p.ts_cutoff
    WHERE address IS NOT NULL
),
activity_stats AS (
    SELECT
        address,
        COUNT(*)                                       AS total_actions,
        SQRT(
             POWER(
               AVG( COS( 2*PI()*EXTRACT(HOUR FROM TO_TIMESTAMP_LTZ("block_timestamp"/1e6))/24 ) ), 2)
             +POWER(
               AVG( SIN( 2*PI()*EXTRACT(HOUR FROM TO_TIMESTAMP_LTZ("block_timestamp"/1e6))/24 ) ), 2)
            )                                         AS R_active_hour,
        COUNT(DISTINCT TO_DATE(TO_TIMESTAMP_LTZ("block_timestamp"/1e6)))
                                                   AS active_days
    FROM activity
    GROUP BY address
    HAVING COUNT(*) > 24
),

/*-----10. COMPREHENSIVE ADDRESS SET ---------------------------*/
all_addr AS (
    SELECT DISTINCT address FROM (
        SELECT "from_address" AS address, "block_timestamp"
          FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES"
        UNION
        SELECT "to_address"   AS address, "block_timestamp"
          FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES"
        UNION
        SELECT "from_address" AS address, "block_timestamp"
          FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRANSACTIONS"
        UNION
        SELECT "to_address"   AS address, "block_timestamp"
          FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRANSACTIONS"
    ) u
    JOIN params p ON u."block_timestamp" < p.ts_cutoff
    WHERE address IS NOT NULL
)

/*------------------------- FINAL OUTPUT ------------------------*/
SELECT
    a.address,
    ROUND( ( COALESCE(in_tr.in_value_wei ,0)
           - COALESCE(out_tr.out_value_wei,0)
           - COALESCE(tx_f.fee_wei        ,0) ) / 1e18 , 4)     AS balance,
    act.R_active_hour,
    act.active_days,
    COALESCE(in_tr.in_trace_count        ,0)  AS in_trace_count,
    COALESCE(in_tr.in_addr_count         ,0)  AS in_addr_count,
    COALESCE(in_tr.in_transfer_count     ,0)  AS in_transfer_count,
    ROUND( COALESCE(in_tr.in_avg_amount  ,0), 4) AS in_avg_amount,
    COALESCE(in_tr.avg_gas_used          ,0)  AS avg_gas_used,
    COALESCE(in_tr.std_gas_used          ,0)  AS std_gas_used,
    COALESCE(out_tr.out_trace_count      ,0)  AS out_trace_count,
    COALESCE(out_tr.out_addr_count       ,0)  AS out_addr_count,
    COALESCE(out_tr.out_transfer_count   ,0)  AS out_transfer_count,
    ROUND( COALESCE(out_tr.out_avg_amount,0), 4) AS out_avg_amount,
    COALESCE(ti.token_in_tnx             ,0)  AS token_in_tnx,
    COALESCE(ti.token_in_type            ,0)  AS token_in_type,
    COALESCE(ti.token_from_addr          ,0)  AS token_from_addr,
    COALESCE(tox.token_out_tnx           ,0)  AS token_out_tnx,
    COALESCE(tox.token_out_type          ,0)  AS token_out_type,
    COALESCE(tox.token_to_addr           ,0)  AS token_to_addr,
    ROUND( COALESCE(rew.reward_amount    ,0), 4) AS reward_amount,
    COALESCE(cc.contract_create_count    ,0)  AS contract_create_count,
    COALESCE(fa.failure_count            ,0)  AS failure_count,
    COALESCE(bc.bytecode_size            ,0)  AS bytecode_size
FROM all_addr                a
LEFT JOIN activity_stats act ON a.address = act.address
LEFT JOIN in_traces      in_tr ON a.address = in_tr.address
LEFT JOIN out_traces     out_tr ON a.address = out_tr.address
LEFT JOIN tx_fees        tx_f   ON a.address = tx_f.address
LEFT JOIN token_in       ti      ON a.address = ti.address
LEFT JOIN token_out      tox     ON a.address = tox.address
LEFT JOIN reward_agg     rew     ON a.address = rew.address
LEFT JOIN contract_create cc     ON a.address = cc.address
LEFT JOIN failures       fa      ON a.address = fa.address
LEFT JOIN bytecode_size  bc      ON a.address = bc.address
WHERE  COALESCE(in_tr.in_trace_count ,0)
     + COALESCE(out_tr.out_trace_count,0)
     + COALESCE(ti.token_in_tnx,0)
     + COALESCE(tox.token_out_tnx,0)
     + COALESCE(rew.reward_amount,0)
     + COALESCE(cc.contract_create_count,0) > 0
;
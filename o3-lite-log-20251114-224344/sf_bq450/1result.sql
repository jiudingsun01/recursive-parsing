WITH
/* ---------------------------------------------------------------
  1)  Cut-off : 2017-01-01 00:00:00  (micro-seconds since epoch)
-----------------------------------------------------------------*/
"cutoff" AS (
    SELECT 1483228800000000::NUMBER AS "ts"
),

/* ---------------------------------------------------------------
  2)  TRACES before cut-off, successful only, excluding
      delegatecall / callcode / staticcall
-----------------------------------------------------------------*/
"traces_base" AS (
    SELECT *
    FROM   ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES" t , "cutoff" c
    WHERE  t."block_timestamp" < c."ts"
      AND  t."status" = 1
      AND (t."call_type" IS NULL
           OR t."call_type" NOT IN ('delegatecall','callcode','staticcall'))
),

/* ---------------------------------------------------------------
  3)  Address temporal activity for R_active_hour & active_days
-----------------------------------------------------------------*/
"addr_activity" AS (
    SELECT
        a."address",
        COUNT(*)                                                        AS "activity_cnt",
        COUNT(DISTINCT DATE_TRUNC('day', a."TS"))                       AS "active_days",
        CASE WHEN COUNT(*) > 24 THEN
             SQRT( POWER(SUM(COS(2*PI()*a."HR"/24)),2)
                 + POWER(SUM(SIN(2*PI()*a."HR"/24)),2) ) / COUNT(*)
        END                                                             AS "R_active_hour"
    FROM (
        /* outgoing side */
        SELECT  "from_address"                      AS "address",
                TO_TIMESTAMP("block_timestamp"/1000000)                AS "TS",
                EXTRACT(hour FROM TO_TIMESTAMP("block_timestamp"/1000000)) AS "HR"
        FROM    "traces_base"
        UNION ALL
        /* incoming side */
        SELECT  "to_address"                        AS "address",
                TO_TIMESTAMP("block_timestamp"/1000000)                AS "TS",
                EXTRACT(hour FROM TO_TIMESTAMP("block_timestamp"/1000000)) AS "HR"
        FROM    "traces_base"
    ) a
    GROUP BY a."address"
),

/* ---------------------------------------------------------------
  4)  Incoming trace metrics
-----------------------------------------------------------------*/
"in_metrics" AS (
    SELECT
        t."to_address"                                              AS "address",
        COUNT(*)                                                    AS "in_trace_count",
        COUNT(DISTINCT t."from_address")                            AS "in_addr_count",
        SUM(CASE WHEN t."value" > 0 THEN 1 ELSE 0 END)              AS "in_transfer_count",
        AVG(CASE WHEN t."value" > 0 THEN t."value"/1e18 END)        AS "in_avg_amount",
        AVG(CASE WHEN t."trace_type" = 'call' THEN t."gas_used" END)   AS "avg_gas_used",
        STDDEV_SAMP(CASE WHEN t."trace_type" = 'call' THEN t."gas_used" END) AS "std_gas_used",
        SUM(t."value")                                              AS "in_total_value"
    FROM   "traces_base" t
    GROUP  BY t."to_address"
),

/* ---------------------------------------------------------------
  5)  Outgoing trace metrics
-----------------------------------------------------------------*/
"out_metrics" AS (
    SELECT
        t."from_address"                                            AS "address",
        COUNT(*)                                                    AS "out_trace_count",
        COUNT(DISTINCT t."to_address")                              AS "out_addr_count",
        SUM(CASE WHEN t."value" > 0 THEN 1 ELSE 0 END)              AS "out_transfer_count",
        AVG(CASE WHEN t."value" > 0 THEN t."value"/1e18 END)        AS "out_avg_amount",
        SUM(t."value")                                              AS "out_total_value"
    FROM   "traces_base" t
    GROUP  BY t."from_address"
),

/* ---------------------------------------------------------------
  6)  Token transfer metrics
-----------------------------------------------------------------*/
"token_base" AS (
    SELECT *
    FROM   ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TOKEN_TRANSFERS" tt , "cutoff" c
    WHERE  tt."block_timestamp" < c."ts"
),
"token_in" AS (
    SELECT
        tt."to_address"                               AS "address",
        COUNT(*)                                      AS "token_in_tnx",
        COUNT(DISTINCT tt."token_address")            AS "token_in_type",
        COUNT(DISTINCT tt."from_address")             AS "token_from_addr"
    FROM   "token_base" tt
    GROUP  BY tt."to_address"
),
"token_out" AS (
    SELECT
        tt."from_address"                             AS "address",
        COUNT(*)                                      AS "token_out_tnx",
        COUNT(DISTINCT tt."token_address")            AS "token_out_type",
        COUNT(DISTINCT tt."to_address")               AS "token_to_addr"
    FROM   "token_base" tt
    GROUP  BY tt."from_address"
),

/* ---------------------------------------------------------------
  7)  Mining rewards
-----------------------------------------------------------------*/
"rewards" AS (
    SELECT
        t."to_address"                                AS "address",
        SUM(t."value")                                AS "reward_wei"
    FROM   "traces_base" t
    WHERE  t."trace_type" = 'reward'
    GROUP  BY t."to_address"
),

/* ---------------------------------------------------------------
  8)  Contract creation counts
-----------------------------------------------------------------*/
"contract_create" AS (
    SELECT
        t."from_address"                              AS "address",
        COUNT(*)                                      AS "contract_create_count"
    FROM   "traces_base" t
    WHERE  t."trace_type" = 'create'
    GROUP  BY t."from_address"
),

/* ---------------------------------------------------------------
  9)  Failed transaction counts
-----------------------------------------------------------------*/
"failure_counts" AS (
    SELECT
        t."from_address"                              AS "address",
        COUNT(*)                                      AS "failure_count"
    FROM   ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES" t , "cutoff" c
    WHERE  t."block_timestamp" < c."ts"
      AND  t."status" = 0
    GROUP  BY t."from_address"
),

/* ---------------------------------------------------------------
 10)  Transaction fees (successful tx only)
-----------------------------------------------------------------*/
"tx_fees" AS (
    SELECT
        tx."from_address"                             AS "address",
        SUM(tx."receipt_gas_used" * tx."gas_price")   AS "fee_wei"
    FROM   ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRANSACTIONS" tx , "cutoff" c
    WHERE  tx."block_timestamp" < c."ts"
      AND  tx."receipt_status" = 1
    GROUP  BY tx."from_address"
),

/* ---------------------------------------------------------------
 11)  Contract bytecode size
-----------------------------------------------------------------*/
"bytecode_sizes" AS (
    SELECT
        ct."address",
        CASE WHEN ct."bytecode" IS NOT NULL
             THEN (LENGTH(ct."bytecode") - 2) / 2
        END                                            AS "bytecode_size"
    FROM   ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."CONTRACTS" ct , "cutoff" c
    WHERE  ct."block_timestamp" < c."ts"
),

/* ---------------------------------------------------------------
 12)  Balance calculation (Wei -> Ether)
-----------------------------------------------------------------*/
"balance_calc" AS (
    SELECT
        ad."address",
        ( COALESCE(im."in_total_value",0)
        +  COALESCE(re."reward_wei",0)
        -  COALESCE(om."out_total_value",0)
        -  COALESCE(fees."fee_wei",0) ) / 1e18                 AS "balance"
    FROM (
        /* universe of addresses with any activity */
        SELECT DISTINCT "address" FROM (
            SELECT "from_address" AS "address" FROM "traces_base"
            UNION
            SELECT "to_address"   AS "address" FROM "traces_base"
            UNION
            SELECT "from_address" AS "address" FROM "token_base"
            UNION
            SELECT "to_address"   AS "address" FROM "token_base"
        )
    ) ad
    LEFT JOIN "in_metrics"       im   ON im."address"   = ad."address"
    LEFT JOIN "out_metrics"      om   ON om."address"   = ad."address"
    LEFT JOIN "rewards"          re   ON re."address"   = ad."address"
    LEFT JOIN "tx_fees"          fees ON fees."address" = ad."address"
)

/* ---------------------------------------------------------------
 13)  Final report
-----------------------------------------------------------------*/
SELECT
    aa."address",

    ROUND(COALESCE(bc."balance",0), 4)                        AS "balance",
    aa."R_active_hour",
    aa."active_days",

    COALESCE(im."in_trace_count",0)      AS "in_trace_count",
    COALESCE(im."in_addr_count",0)       AS "in_addr_count",
    COALESCE(im."in_transfer_count",0)   AS "in_transfer_count",
    COALESCE(ROUND(im."in_avg_amount",4),0) AS "in_avg_amount",
    COALESCE(im."avg_gas_used",0)        AS "avg_gas_used",
    COALESCE(im."std_gas_used",0)        AS "std_gas_used",

    COALESCE(om."out_trace_count",0)     AS "out_trace_count",
    COALESCE(om."out_addr_count",0)      AS "out_addr_count",
    COALESCE(om."out_transfer_count",0)  AS "out_transfer_count",
    COALESCE(ROUND(om."out_avg_amount",4),0) AS "out_avg_amount",

    COALESCE(ti."token_in_tnx",0)        AS "token_in_tnx",
    COALESCE(ti."token_in_type",0)       AS "token_in_type",
    COALESCE(ti."token_from_addr",0)     AS "token_from_addr",
    COALESCE(tox."token_out_tnx",0)      AS "token_out_tnx",
    COALESCE(tox."token_out_type",0)     AS "token_out_type",
    COALESCE(tox."token_to_addr",0)      AS "token_to_addr",

    COALESCE(re."reward_wei",0)/1e18     AS "reward_amount",
    COALESCE(cc."contract_create_count",0) AS "contract_create_count",
    COALESCE(fc."failure_count",0)       AS "failure_count",
    COALESCE(bs."bytecode_size",0)       AS "bytecode_size"

FROM        "addr_activity"            aa
LEFT JOIN   "balance_calc"             bc  ON bc."address" = aa."address"
LEFT JOIN   "in_metrics"               im  ON im."address" = aa."address"
LEFT JOIN   "out_metrics"              om  ON om."address" = aa."address"
LEFT JOIN   "token_in"                 ti  ON ti."address" = aa."address"
LEFT JOIN   "token_out"                tox ON tox."address" = aa."address"
LEFT JOIN   "rewards"                  re  ON re."address" = aa."address"
LEFT JOIN   "contract_create"          cc  ON cc."address" = aa."address"
LEFT JOIN   "failure_counts"           fc  ON fc."address" = aa."address"
LEFT JOIN   "bytecode_sizes"           bs  ON bs."address" = aa."address"
ORDER BY    "balance" DESC;
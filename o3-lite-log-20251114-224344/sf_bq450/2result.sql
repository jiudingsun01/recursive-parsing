/* ==========================================================
   Comprehensive Ethereum-address report (activity before 2017-01-01)
   ========================================================== */
WITH
/* ---------- constants ------------------------------------ */
params AS (
    /* 2017-01-01 00:00:00 UTC in micro-seconds               */
    SELECT 1483228800000000::NUMBER       AS ts_limit
),
/* ---------- traces (successful, cleaned) ----------------- */
traces_clean AS (
    SELECT
        "block_timestamp",
        "block_number",
        /* ensure integer Wei                               */
        COALESCE("value",0)::NUMBER(38,0)       AS value_wei,
        LOWER("from_address")                   AS from_addr,
        LOWER("to_address")                     AS to_addr,
        "gas_used",
        "call_type",
        "trace_type",
        "status"
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES", params
    WHERE   "block_timestamp" < ts_limit
        AND "status" = 1
        AND ( "call_type" IS NULL
              OR "call_type" NOT IN ('delegatecall','callcode','staticcall') )
),
/* ---------- ETH in/out & transaction metrics ------------- */
eth_stats AS (
    SELECT
        address,
        SUM(CASE WHEN dir = 'in'  THEN value_wei ELSE 0 END)          AS total_in_wei,
        SUM(CASE WHEN dir = 'out' THEN value_wei ELSE 0 END)          AS total_out_wei,
        SUM(CASE WHEN dir = 'in'  THEN 1 ELSE 0 END)                  AS in_trace_count,
        SUM(CASE WHEN dir = 'out' THEN 1 ELSE 0 END)                  AS out_trace_count,
        COUNT(DISTINCT CASE WHEN dir = 'in'  THEN peer END)           AS in_addr_count,
        COUNT(DISTINCT CASE WHEN dir = 'out' THEN peer END)           AS out_addr_count,
        SUM(CASE WHEN dir = 'in'  AND value_wei > 0 THEN 1 ELSE 0 END)   AS in_transfer_count,
        SUM(CASE WHEN dir = 'out' AND value_wei > 0 THEN 1 ELSE 0 END)   AS out_transfer_count,
        AVG(CASE WHEN dir = 'in'  AND value_wei > 0 THEN value_wei END)  AS in_avg_amount_wei,
        AVG(CASE WHEN dir = 'out' AND value_wei > 0 THEN value_wei END)  AS out_avg_amount_wei,
        AVG(CASE WHEN dir = 'in' AND "trace_type" = 'call' AND "call_type" = 'call'
                 THEN "gas_used" END)                                AS avg_gas_used,
        STDDEV_SAMP(CASE WHEN dir = 'in' AND "trace_type" = 'call' AND "call_type" = 'call'
                         THEN "gas_used" END)                        AS std_gas_used
    FROM (
        /* outgoing side */
        SELECT  from_addr  AS address,
                to_addr    AS peer,
                value_wei,
                "gas_used",
                "call_type",
                "trace_type",
                'out'      AS dir
        FROM traces_clean
        UNION ALL
        /* incoming side */
        SELECT  to_addr    AS address,
                from_addr  AS peer,
                value_wei,
                "gas_used",
                "call_type",
                "trace_type",
                'in'       AS dir
        FROM traces_clean
    ) v
    GROUP BY address
),
/* ---------- hourly activity & active days ---------------- */
activity AS (
    SELECT
        address,
        COUNT(*)                                                   AS activity_count,
        SQRT( POWER(AVG(COS(2*PI()*hr/24)),2)
            + POWER(AVG(SIN(2*PI()*hr/24)),2) )                   AS r_active_hour,
        COUNT(DISTINCT act_day)                                   AS active_days
    FROM (
        SELECT
            LOWER(addr)                                           AS address,
            EXTRACT(hour FROM TO_TIMESTAMP_NTZ(FLOOR("block_timestamp"/1000000))) AS hr,
            DATE_TRUNC('day', TO_TIMESTAMP_NTZ(FLOOR("block_timestamp"/1000000))) AS act_day
        FROM (
            SELECT "block_timestamp", from_addr AS addr FROM traces_clean
            UNION ALL
            SELECT "block_timestamp", to_addr   AS addr FROM traces_clean
        )
    ) h
    GROUP BY address
),
/* ---------- ERC-20 token transfers ----------------------- */
token_transfers_clean AS (
    SELECT
        "block_timestamp",
        LOWER("from_address")   AS from_addr,
        LOWER("to_address")     AS to_addr,
        LOWER("token_address")  AS token_addr
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TOKEN_TRANSFERS", params
    WHERE "block_timestamp" < ts_limit
),
token_stats AS (
    SELECT
        address,
        SUM( CASE WHEN dir='in'  THEN 1 ELSE 0 END )                       AS token_in_tnx,
        SUM( CASE WHEN dir='out' THEN 1 ELSE 0 END )                       AS token_out_tnx,
        COUNT(DISTINCT CASE WHEN dir='in'  THEN token_addr END)            AS token_in_type,
        COUNT(DISTINCT CASE WHEN dir='out' THEN token_addr END)            AS token_out_type,
        COUNT(DISTINCT CASE WHEN dir='in'  THEN peer END)                  AS token_from_addr,
        COUNT(DISTINCT CASE WHEN dir='out' THEN peer END)                  AS token_to_addr
    FROM (
        SELECT to_addr   AS address, 'in'  AS dir, token_addr, from_addr AS peer
        FROM   token_transfers_clean
        UNION ALL
        SELECT from_addr AS address, 'out' AS dir, token_addr, to_addr   AS peer
        FROM   token_transfers_clean
    ) t
    GROUP BY address
),
/* ---------- mining rewards --------------------------------*/
rewards AS (
    SELECT
        LOWER("to_address")                       AS address,
        SUM(COALESCE("value",0))::NUMBER(38,0)    AS reward_wei
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES", params
    WHERE   "block_timestamp" < ts_limit
        AND "trace_type" = 'reward'
    GROUP BY address
),
/* ---------- contract creations ---------------------------- */
contract_create AS (
    SELECT
        LOWER("from_address")                     AS address,
        COUNT(*)                                  AS contract_create_count
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES", params
    WHERE   "block_timestamp" < ts_limit
        AND "trace_type" = 'create'
        AND "status" = 1
    GROUP BY address
),
/* ---------- failed transactions --------------------------- */
failures AS (
    SELECT
        LOWER("from_address")                     AS address,
        COUNT(*)                                  AS failure_count
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES", params
    WHERE   "block_timestamp" < ts_limit
        AND "status" = 0
    GROUP BY address
),
/* ---------- contract byte-code size ----------------------- */
bytecode AS (
    SELECT
        LOWER("address")                          AS address,
        /* length in bytes, strip 0x prefix if present       */
        (CASE WHEN "bytecode" IS NULL THEN NULL
              ELSE (LENGTH("bytecode") - 2)/2 END) AS bytecode_size
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."CONTRACTS", params
    WHERE "block_timestamp" < ts_limit
),
/* ---------- transaction fees (successful tx only) -------- */
fees AS (
    SELECT
        LOWER("from_address")                     AS address,
        SUM( ("gas_price" * "receipt_gas_used")::NUMBER(38,0) )  AS total_fee_wei
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRANSACTIONS", params
    WHERE   "block_timestamp" < ts_limit
        AND "receipt_status" = 1
    GROUP BY address
),
/* ---------- union of all addresses involved ---------------*/
all_addresses AS (
    SELECT DISTINCT address FROM (
        SELECT from_addr AS address FROM traces_clean
        UNION
        SELECT to_addr   AS address FROM traces_clean
        UNION
        SELECT from_addr AS address FROM token_transfers_clean
        UNION
        SELECT to_addr   AS address FROM token_transfers_clean
        UNION
        SELECT address   AS address FROM bytecode
        UNION
        SELECT address   AS address FROM rewards
    )
)
/* ===================== final select =======================*/
SELECT
    a.address                                         AS "address",

    /* ------- balance (ETH) ------------------------------- */
    ROUND( (COALESCE(es.total_in_wei,0)
          - COALESCE(es.total_out_wei,0)
          - COALESCE(f.total_fee_wei,0)) / 1e18 , 4)  AS "balance",

    /* ------- activity metrics ---------------------------- */
    CASE WHEN COALESCE(act.activity_count,0) > 24
         THEN ROUND(act.r_active_hour,4) END          AS "R_active_hour",
    COALESCE(act.active_days,0)                       AS "active_days",

    /* ------- incoming tx metrics ------------------------- */
    COALESCE(es.in_trace_count,0)                     AS "in_trace_count",
    COALESCE(es.in_addr_count,0)                      AS "in_addr_count",
    COALESCE(es.in_transfer_count,0)                  AS "in_transfer_count",
    ROUND(COALESCE(es.in_avg_amount_wei,0)/1e18,4)    AS "in_avg_amount",
    ROUND(COALESCE(es.avg_gas_used,0),4)              AS "avg_gas_used",
    ROUND(COALESCE(es.std_gas_used,0),4)              AS "std_gas_used",

    /* ------- outgoing tx metrics ------------------------- */
    COALESCE(es.out_trace_count,0)                    AS "out_trace_count",
    COALESCE(es.out_addr_count,0)                     AS "out_addr_count",
    COALESCE(es.out_transfer_count,0)                 AS "out_transfer_count",
    ROUND(COALESCE(es.out_avg_amount_wei,0)/1e18,4)   AS "out_avg_amount",

    /* ------- ERC-20 token metrics ------------------------ */
    COALESCE(ts.token_in_tnx,0)                       AS "token_in_tnx",
    COALESCE(ts.token_in_type,0)                      AS "token_in_type",
    COALESCE(ts.token_from_addr,0)                    AS "token_from_addr",
    COALESCE(ts.token_out_tnx,0)                      AS "token_out_tnx",
    COALESCE(ts.token_out_type,0)                     AS "token_out_type",
    COALESCE(ts.token_to_addr,0)                      AS "token_to_addr",

    /* ------- rewards & contracts ------------------------- */
    ROUND(COALESCE(r.reward_wei,0)/1e18,4)            AS "reward_amount",
    COALESCE(cc.contract_create_count,0)              AS "contract_create_count",

    /* ------- failures & bytecode ------------------------- */
    COALESCE(fl.failure_count,0)                      AS "failure_count",
    b.bytecode_size                                   AS "bytecode_size"

FROM            all_addresses      a
LEFT JOIN       eth_stats          es  ON a.address = es.address
LEFT JOIN       fees               f   ON a.address = f.address
LEFT JOIN       activity           act ON a.address = act.address
LEFT JOIN       token_stats        ts  ON a.address = ts.address
LEFT JOIN       rewards            r   ON a.address = r.address
LEFT JOIN       contract_create    cc  ON a.address = cc.address
LEFT JOIN       failures           fl  ON a.address = fl.address
LEFT JOIN       bytecode           b   ON a.address = b.address

/* eliminate addresses with absolutely no transactions */
WHERE COALESCE(es.in_trace_count,0)
    + COALESCE(es.out_trace_count,0)
    + COALESCE(ts.token_in_tnx,0)
    + COALESCE(ts.token_out_tnx,0)
    + COALESCE(r.reward_wei,0)
    + COALESCE(cc.contract_create_count,0) > 0
;
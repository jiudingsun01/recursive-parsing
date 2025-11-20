/* ============================================================================
   Comprehensive Ethereum-address report for all activity prior to 2017-01-01
   ETH figures are displayed in Ether (Wei ÷ 1e18) and rounded to 4 decimals
============================================================================ */
WITH
/* -------------------------- Time Cut-off ---------------------------------- */
cutoff AS (
    SELECT 1483228800000000::NUMBER AS ts_cutoff          -- 2017-01-01 00:00:00 UTC (µs)
),

/* ------------------- Successful top-level transactions -------------------- */
tx_success AS (
    SELECT
        "hash",
        "block_timestamp",
        "from_address",
        "to_address",
        CAST("value" AS FLOAT)                                         AS val_wei,
        COALESCE(CAST("gas_price" AS FLOAT) *
                 CAST("receipt_gas_used" AS FLOAT),0)                  AS fee_wei,
        CAST("gas_price" AS FLOAT)                                     AS gas_price,
        CAST("receipt_gas_used" AS FLOAT)                              AS gas_used
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRANSACTIONS" t
    JOIN cutoff c ON t."block_timestamp" < c.ts_cutoff
    WHERE t."receipt_status" IS NULL OR t."receipt_status" != 0        -- treat NULL as success
),

/* ----------------------------- All transactions --------------------------- */
tx_all AS (     --  used only to count “activity”; includes failed ones, too
    SELECT
        "hash",
        "block_timestamp",
        "from_address",
        "to_address"
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRANSACTIONS" t
    JOIN cutoff c ON t."block_timestamp" < c.ts_cutoff
),

/* -------------------- Outgoing summary (successful tx) -------------------- */
out_tx AS (
    SELECT
        "from_address"                                                 AS address,
        COUNT(*)                                                       AS out_trace_count,
        COUNT(DISTINCT "to_address")                                   AS out_addr_count,
        COUNT_IF(val_wei > 0)                                          AS out_transfer_count,
        AVG(CASE WHEN val_wei > 0 THEN val_wei/1e18 END)               AS out_avg_amount,
        SUM(val_wei)                                                   AS out_value_sum,
        SUM(fee_wei)                                                   AS total_fees
    FROM tx_success
    GROUP BY "from_address"
),

/* -------------------- Incoming summary (successful tx) -------------------- */
in_tx AS (
    SELECT
        "to_address"                                                   AS address,
        COUNT(*)                                                       AS in_trace_count,
        COUNT(DISTINCT "from_address")                                 AS in_addr_count,
        COUNT_IF(val_wei > 0)                                          AS in_transfer_count,
        AVG(CASE WHEN val_wei > 0 THEN val_wei/1e18 END)               AS in_avg_amount,
        SUM(val_wei)                                                   AS in_value_sum
    FROM tx_success
    GROUP BY "to_address"
),

/* -------------------------- Token transfers ------------------------------- */
tok AS (
    SELECT *
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TOKEN_TRANSFERS" tt
    JOIN cutoff c ON tt."block_timestamp" < c.ts_cutoff
),
token_in AS (
    SELECT
        "to_address"                                                   AS address,
        COUNT(*)                                                       AS token_in_tnx,
        COUNT(DISTINCT "token_address")                                AS token_in_type,
        COUNT(DISTINCT "from_address")                                 AS token_from_addr
    FROM tok GROUP BY "to_address"
),
token_out AS (
    SELECT
        "from_address"                                                 AS address,
        COUNT(*)                                                       AS token_out_tnx,
        COUNT(DISTINCT "token_address")                                AS token_out_type,
        COUNT(DISTINCT "to_address")                                   AS token_to_addr
    FROM tok GROUP BY "from_address"
),

/* ----------------------------- All traces --------------------------------- */
traces_all AS (
    SELECT *
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES" tr
    JOIN cutoff c ON tr."block_timestamp" < c.ts_cutoff
),

/* -------------------- Gas stats for incoming “call” traces ---------------- */
in_call_gas AS (
    SELECT
        "to_address"                                                   AS address,
        AVG("gas_used")                                                AS avg_gas_used,
        STDDEV_SAMP("gas_used")                                        AS std_gas_used
    FROM traces_all
    WHERE "trace_type" = 'call'
      AND ( "call_type" IS NULL
            OR "call_type" NOT IN ('delegatecall','callcode','staticcall') )
      AND ( "status" IS NULL OR "status" != 0 )
    GROUP BY "to_address"
),

/* ------------------------ Mining rewards summary -------------------------- */
rewards AS (
    SELECT
        "to_address"                                                   AS address,
        SUM("value")/1e18                                              AS reward_amount
    FROM traces_all
    WHERE "trace_type" = 'reward'
    GROUP BY "to_address"
),

/* ------------------------- Contract creations ----------------------------- */
contract_creates AS (
    SELECT
        "from_address"                                                 AS address,
        COUNT(*)                                                       AS contract_create_count
    FROM traces_all
    WHERE "trace_type" = 'create'
    GROUP BY "from_address"
),

/* -------------------------- Failed transactions --------------------------- */
failures AS (
    SELECT
        "from_address"                                                 AS address,
        COUNT(*)                                                       AS failure_count
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRANSACTIONS" t
    JOIN cutoff c ON t."block_timestamp" < c.ts_cutoff
    WHERE t."receipt_status" = 0
    GROUP BY "from_address"
),

/* ----------------------------- Bytecode size ------------------------------ */
bytecode AS (
    SELECT
        "address"                                                      AS addr,
        COALESCE( (LENGTH("bytecode") - 2) / 2 , 0)                    AS bytecode_size
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."CONTRACTS" ct
    JOIN cutoff c ON ct."block_timestamp" < c.ts_cutoff
),

/* ------------------------- Activity events union -------------------------- */
events AS (
    SELECT "from_address" AS address, "block_timestamp" FROM tx_all
    UNION ALL
    SELECT "to_address"   AS address, "block_timestamp" FROM tx_all
    UNION ALL
    SELECT "from_address" AS address, "block_timestamp" FROM traces_all WHERE "from_address" IS NOT NULL
    UNION ALL
    SELECT "to_address"   AS address, "block_timestamp" FROM traces_all   WHERE "to_address"   IS NOT NULL
    UNION ALL
    SELECT "from_address" AS address, "block_timestamp" FROM tok         WHERE "from_address" IS NOT NULL
    UNION ALL
    SELECT "to_address"   AS address, "block_timestamp" FROM tok         WHERE "to_address"   IS NOT NULL
),

/* ---------------------- Activity metrics (hours, days) -------------------- */
activity AS (
    SELECT
        address                                                        AS addr,
        COUNT(*)                                                       AS cnt_activities,
        COUNT(DISTINCT DATE_TRUNC('day',
              TO_TIMESTAMP_LTZ("block_timestamp"/1000000)))            AS active_days,
        /* components for R statistic */
        SUM(COS(2*PI()*EXTRACT(hour FROM
              TO_TIMESTAMP_LTZ("block_timestamp"/1000000))/24))        AS sum_cos,
        SUM(SIN(2*PI()*EXTRACT(hour FROM
              TO_TIMESTAMP_LTZ("block_timestamp"/1000000))/24))        AS sum_sin
    FROM events
    GROUP BY address
),
activity_final AS (
    SELECT
        addr,
        cnt_activities,
        active_days,
        CASE WHEN cnt_activities > 24 THEN
             SQRT(POWER(sum_cos / cnt_activities ,2) +
                  POWER(sum_sin / cnt_activities ,2))
        ELSE NULL END                                                  AS R_active_hour
    FROM activity
),

/* ------------------------ Master address list ----------------------------- */
addr_all AS (
    SELECT DISTINCT addr FROM activity_final
)

/* ============================== Final report ============================== */
SELECT
    a.addr                                                             AS "address",

    /* Net balance = in_value − out_value − fees  (ETH) */
    ROUND( (COALESCE(in_tx.in_value_sum ,0)
          - COALESCE(out_tx.out_value_sum,0)
          - COALESCE(out_tx.total_fees  ,0)) / 1e18 , 4)               AS "balance",

    a.R_active_hour,
    a.active_days,

    /* Incoming metrics */
    COALESCE(in_tx.in_trace_count ,0)                                  AS "in_trace_count",
    COALESCE(in_tx.in_addr_count  ,0)                                  AS "in_addr_count",
    COALESCE(in_tx.in_transfer_count,0)                                AS "in_transfer_count",
    ROUND(COALESCE(in_tx.in_avg_amount,0),4)                           AS "in_avg_amount",
    ROUND(COALESCE(g.avg_gas_used ,0),4)                               AS "avg_gas_used",
    ROUND(COALESCE(g.std_gas_used ,0),4)                               AS "std_gas_used",

    /* Outgoing metrics */
    COALESCE(out_tx.out_trace_count ,0)                                AS "out_trace_count",
    COALESCE(out_tx.out_addr_count  ,0)                                AS "out_addr_count",
    COALESCE(out_tx.out_transfer_count,0)                              AS "out_transfer_count",
    ROUND(COALESCE(out_tx.out_avg_amount,0),4)                         AS "out_avg_amount",

    /* Token metrics */
    COALESCE(ti.token_in_tnx ,0)                                       AS "token_in_tnx",
    COALESCE(ti.token_in_type,0)                                       AS "token_in_type",
    COALESCE(ti.token_from_addr,0)                                     AS "token_from_addr",
    COALESCE(to_.token_out_tnx ,0)                                     AS "token_out_tnx",
    COALESCE(to_.token_out_type,0)                                     AS "token_out_type",
    COALESCE(to_.token_to_addr ,0)                                     AS "token_to_addr",

    /* Other metrics */
    ROUND(COALESCE(r.reward_amount,0),4)                               AS "reward_amount",
    COALESCE(cc.contract_create_count,0)                               AS "contract_create_count",
    COALESCE(f.failure_count,0)                                        AS "failure_count",
    COALESCE(b.bytecode_size,0)                                        AS "bytecode_size"

FROM addr_all                   l
JOIN activity_final         a  ON l.addr = a.addr
LEFT JOIN in_tx             ON l.addr = in_tx.address
LEFT JOIN out_tx            ON l.addr = out_tx.address
LEFT JOIN in_call_gas    g   ON l.addr = g.address
LEFT JOIN token_in        ti  ON l.addr = ti.address
LEFT JOIN token_out       to_ ON l.addr = to_.address
LEFT JOIN rewards         r   ON l.addr = r.address
LEFT JOIN contract_creates cc ON l.addr = cc.address
LEFT JOIN failures        f   ON l.addr = f.address
LEFT JOIN bytecode        b   ON l.addr = b.addr

/* keep only addresses with at least one activity before cut-off */
WHERE a.cnt_activities > 0;
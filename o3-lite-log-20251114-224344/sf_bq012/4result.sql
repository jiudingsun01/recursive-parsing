WITH trace_deltas AS (   /* incoming / outgoing ETH from successful traces (no delegate/callcode/staticcall) */
    /* incoming value (+) */
    SELECT  LOWER("to_address")   AS address ,
            SUM("value")          AS delta
    FROM    ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES"
    WHERE   "status" = 1
        AND ("call_type" IS NULL OR LOWER("call_type") NOT IN ('delegatecall','callcode','staticcall'))
        AND "to_address" IS NOT NULL
    GROUP BY 1

    UNION ALL

    /* outgoing value (-) */
    SELECT  LOWER("from_address") AS address ,
            -SUM("value")         AS delta
    FROM    ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES"
    WHERE   "status" = 1
        AND ("call_type" IS NULL OR LOWER("call_type") NOT IN ('delegatecall','callcode','staticcall'))
        AND "from_address" IS NOT NULL
    GROUP BY 1
),

/* gas-fee transfers: sender pays fee (-), miner receives fee (+) */
fee_calcs AS (
    SELECT  LOWER(t."from_address") AS sender ,
            LOWER(b."miner")        AS miner ,
            (t."receipt_gas_used" * t."gas_price") AS fee
    FROM    ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRANSACTIONS" t
    JOIN    ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."BLOCKS" b
            ON t."block_hash" = b."hash"
    WHERE   t."receipt_status" = 1
        AND t."receipt_gas_used" IS NOT NULL
        AND t."gas_price" IS NOT NULL
),

fee_deltas AS (
    /* miner earns fee (+) */
    SELECT  miner  AS address ,
            SUM(fee)     AS delta
    FROM    fee_calcs
    GROUP BY miner

    UNION ALL

    /* sender pays fee (-) */
    SELECT  sender AS address ,
            -SUM(fee)    AS delta
    FROM    fee_calcs
    GROUP BY sender
),

/* combine all balance changes */
all_deltas AS (
    SELECT * FROM trace_deltas
    UNION ALL
    SELECT * FROM fee_deltas
),

balances AS (
    SELECT  address ,
            SUM(delta) AS balance_wei
    FROM    all_deltas
    WHERE   address IS NOT NULL
        AND address <> '0x0000000000000000000000000000000000000000'
    GROUP BY address
),

/* top 10 addresses by net balance */
top10 AS (
    SELECT  balance_wei
    FROM    balances
    ORDER BY balance_wei DESC
    LIMIT 10
)

/* average balance in quadrillions (10^15), rounded to two decimals */
SELECT  ROUND( AVG(balance_wei / POWER(10,15)) , 2) AS "AVERAGE_BALANCE_QUADRILLIONS"
FROM    top10;
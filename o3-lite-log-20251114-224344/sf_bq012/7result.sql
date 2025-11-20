WITH
/* ----------------------------------------------------
1.  ETH transfers coming from execution traces
    – keep only successful traces
    – drop delegatecall / callcode / staticcall
---------------------------------------------------- */
trace_in AS (
    SELECT
        LOWER("to_address")   AS address ,
        SUM(CAST("value" AS NUMBER(38,0))) AS delta
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRACES
    WHERE "status" = 1
      AND "to_address" IS NOT NULL
      AND ( "call_type" IS NULL
            OR LOWER("call_type") NOT IN ('delegatecall','callcode','staticcall') )
    GROUP BY LOWER("to_address")
),
trace_out AS (
    SELECT
        LOWER("from_address") AS address ,
        -SUM(CAST("value" AS NUMBER(38,0))) AS delta
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRACES
    WHERE "status" = 1
      AND "from_address" IS NOT NULL
      AND ( "call_type" IS NULL
            OR LOWER("call_type") NOT IN ('delegatecall','callcode','staticcall') )
    GROUP BY LOWER("from_address")
),

/* ----------------------------------------------------
2.  Gas-fee related movements (successful tx only)
    – miners earn the fees
    – senders pay (lose) the fees
---------------------------------------------------- */
tx_fees_sender AS (
    SELECT
        LOWER(t."from_address") AS address ,
        -SUM(
            CAST(t."gas_price" AS NUMBER(38,0)) * CAST(t."receipt_gas_used" AS NUMBER(38,0))
        ) AS delta
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRANSACTIONS t
    WHERE (t."receipt_status" = 1 OR t."receipt_status" IS NULL)   -- pre-Byzantium txs have NULL
    GROUP BY LOWER(t."from_address")
),
tx_fees_miner AS (
    SELECT
        LOWER(b."miner") AS address ,
        SUM(
            CAST(t."gas_price" AS NUMBER(38,0)) * CAST(t."receipt_gas_used" AS NUMBER(38,0))
        ) AS delta
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.TRANSACTIONS t
    JOIN ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN.BLOCKS b
          ON t."block_number" = b."number"
    WHERE (t."receipt_status" = 1 OR t."receipt_status" IS NULL)
    GROUP BY LOWER(b."miner")
),

/* ----------------------------------------------------
3.  Union every balance-affecting delta
---------------------------------------------------- */
all_deltas AS (
    SELECT * FROM trace_in
    UNION ALL
    SELECT * FROM trace_out
    UNION ALL
    SELECT * FROM tx_fees_sender
    UNION ALL
    SELECT * FROM tx_fees_miner
),

/* ----------------------------------------------------
4.  Net balance per address
---------------------------------------------------- */
balances AS (
    SELECT
        address,
        SUM(delta) AS net_balance
    FROM all_deltas
    WHERE address IS NOT NULL
      AND address <> '0x0000000000000000000000000000000000000000'
    GROUP BY address
),

/* ----------------------------------------------------
5.  Top-10 addresses by net balance
---------------------------------------------------- */
top10 AS (
    SELECT
        net_balance
    FROM balances
    ORDER BY net_balance DESC
    LIMIT 10
)

/* ----------------------------------------------------
6.  Final answer – average balance in quadrillions (10^15 Wei)
---------------------------------------------------- */
SELECT
    ROUND(AVG(net_balance / 1e15), 2) AS "average_balance_quadrillions"
FROM top10;
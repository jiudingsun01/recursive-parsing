WITH trace_transfers AS (
    /* 1. Net value moved by regular (successful) CALL traces
       – add to receiver, subtract from sender
       – ignore delegatecall / callcode / staticcall
    */
    SELECT
        LOWER("to_address")   AS address,
        SUM(CAST("value" AS NUMBER(38,0))) AS amount
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES"
    WHERE "status" = 1
      AND "trace_type" = 'call'
      AND ( "call_type" IS NULL OR "call_type" NOT IN ('delegatecall','callcode','staticcall') )
      AND "to_address" IS NOT NULL
    GROUP BY LOWER("to_address")

    UNION ALL

    SELECT
        LOWER("from_address") AS address,
        -SUM(CAST("value" AS NUMBER(38,0))) AS amount
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRACES"
    WHERE "status" = 1
      AND "trace_type" = 'call'
      AND ( "call_type" IS NULL OR "call_type" NOT IN ('delegatecall','callcode','staticcall') )
      AND "from_address" IS NOT NULL
    GROUP BY LOWER("from_address")
),
gas_paid_by_senders AS (
    /* 2. Gas fees paid by transaction senders (deduct from sender balances) */
    SELECT
        LOWER("from_address") AS address,
        -SUM(
            COALESCE(CAST("gas_price"        AS NUMBER(38,0)),0) *
            COALESCE(CAST("receipt_gas_used" AS NUMBER(38,0)),0)
        ) AS amount
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRANSACTIONS"
    WHERE "from_address" IS NOT NULL
    GROUP BY LOWER("from_address")
),
gas_fees_to_miners AS (
    /* 3. Gas fees received by miners (add to miner balances) */
    SELECT
        LOWER(b."miner") AS address,
        SUM(
            COALESCE(CAST(t."gas_price"        AS NUMBER(38,0)),0) *
            COALESCE(CAST(t."receipt_gas_used" AS NUMBER(38,0)),0)
        ) AS amount
    FROM ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."TRANSACTIONS" t
    JOIN ETHEREUM_BLOCKCHAIN.ETHEREUM_BLOCKCHAIN."BLOCKS" b
          ON t."block_hash" = b."hash"
    WHERE b."miner" IS NOT NULL
    GROUP BY LOWER(b."miner")
),
all_movements AS (
    /* 4. Combine every balance-affecting movement */
    SELECT * FROM trace_transfers
    UNION ALL
    SELECT * FROM gas_paid_by_senders
    UNION ALL
    SELECT * FROM gas_fees_to_miners
),
balances AS (
    /* 5. Aggregate to current net balance per address */
    SELECT
        address,
        SUM(amount) AS balance_wei
    FROM all_movements
    WHERE address IS NOT NULL
    GROUP BY address
),
top10 AS (
    /* 6. Pick the 10 richest addresses (by Wei) */
    SELECT
        balance_wei
    FROM balances
    ORDER BY balance_wei DESC
    LIMIT 10
)
-- 7. Average balance of the top 10, expressed in quadrillions of Wei (10^15) and rounded
SELECT
    ROUND(AVG(balance_wei / 1e15), 2) AS "AVERAGE_BALANCE_QUADRILLIONS"
FROM top10;
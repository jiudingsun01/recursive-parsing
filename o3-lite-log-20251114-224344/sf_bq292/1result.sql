WITH 

-- 1. Aggregate all outputs per transaction to know how many outputs,
--    their total value and whether at least two outputs share the same value
OUTPUTS_AGG AS (
    SELECT 
        "transaction_hash",
        DATE_TRUNC('month',
                   TO_TIMESTAMP_NTZ(MIN("block_timestamp")/1000000)
                  )                                               AS month,
        COUNT(*)                                                  AS output_cnt,
        COUNT(DISTINCT "value")                                   AS distinct_val_cnt,
        SUM("value")                                              AS output_value
    FROM CRYPTO.CRYPTO_BITCOIN."OUTPUTS"
    WHERE TO_TIMESTAMP_NTZ("block_timestamp"/1000000) >= '2023-07-01'
    GROUP BY "transaction_hash"
),

-- 2. Aggregate all inputs per transaction to get input count and total value
INPUTS_AGG AS (
    SELECT
        "transaction_hash",
        COUNT(*)                     AS input_cnt,
        SUM("value")                 AS input_value
    FROM CRYPTO.CRYPTO_BITCOIN."INPUTS"
    WHERE TO_TIMESTAMP_NTZ("block_timestamp"/1000000) >= '2023-07-01'
    GROUP BY "transaction_hash"
),

-- 3. Join the two aggregates; transactions missing inputs are coinbase and excluded
TX_JOINED AS (
    SELECT
        o.month,
        o."transaction_hash",
        o.output_cnt,
        o.output_value,
        o.distinct_val_cnt,
        i.input_cnt,
        i.input_value,
        (i.input_cnt + o.output_cnt)                      AS utxo_in_tx
    FROM OUTPUTS_AGG o
    JOIN INPUTS_AGG  i
      ON o."transaction_hash" = i."transaction_hash"
),

-- 4. Classify CoinJoin transactions
CLASSIFIED AS (
    SELECT
        month,
        "transaction_hash",
        input_cnt,
        output_cnt,
        input_value,
        output_value,
        utxo_in_tx,
        CASE 
            WHEN output_cnt > 2                       -- more than two outputs
                 AND output_value <= input_value       -- spends at least as much as it receives
                 AND output_cnt > distinct_val_cnt     -- at least two outputs have identical value
            THEN 1 ELSE 0 
        END                                            AS is_coinjoin
    FROM TX_JOINED
)

-- 5. Compute monthly percentages
SELECT
    month                                                       AS "MONTH",
    ROUND(100 * SUM(is_coinjoin)::FLOAT / COUNT(*),         4) AS "COINJOIN_TX_PERCENT",
    ROUND(
        100 * SUM(CASE WHEN is_coinjoin = 1 THEN utxo_in_tx ELSE 0 END)::FLOAT
           / SUM(utxo_in_tx),                                4) AS "COINJOIN_UTXO_PERCENT",
    ROUND(
        100 * SUM(CASE WHEN is_coinjoin = 1 THEN input_value ELSE 0 END)::FLOAT
           / SUM(input_value),                               4) AS "COINJOIN_VOLUME_PERCENT"
FROM CLASSIFIED
GROUP BY month
ORDER BY month;
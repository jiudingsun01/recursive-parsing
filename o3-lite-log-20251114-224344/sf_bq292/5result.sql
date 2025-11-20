WITH tx AS (   -- 1. Bitcoin transactions (non-coinbase) since 2023-07-01
    SELECT
        t."hash"                                                     AS tx_hash,
        DATE_TRUNC('MONTH', TO_TIMESTAMP_NTZ(t."block_timestamp"/1e6)) AS month,
        COALESCE(t."input_value",  0)                                 AS input_value,
        COALESCE(t."output_value", 0)                                 AS output_value,
        COALESCE(t."output_count", 0)                                 AS output_count,
        COALESCE(ARRAY_SIZE(t."inputs"), 0)                           AS input_count
    FROM CRYPTO.CRYPTO_BITCOIN."TRANSACTIONS" t
    WHERE t."is_coinbase" = FALSE
      AND t."block_timestamp" >= 1688169600000000                     -- 2023-07-01 in µs
),                                                                    
-- 2. Identify transactions with ≥2 outputs of identical value
dup_outputs AS (
    SELECT
        sub.tx_hash,
        MAX(CASE WHEN sub.cnt >= 2 THEN 1 ELSE 0 END) AS has_dup
    FROM (
        SELECT
            o."transaction_hash" AS tx_hash,
            o."value",
            COUNT(*) AS cnt
        FROM CRYPTO.CRYPTO_BITCOIN."OUTPUTS" o
        WHERE o."transaction_hash" IN (SELECT tx_hash FROM tx)        -- limit to period
        GROUP BY o."transaction_hash", o."value"
    ) sub
    GROUP BY sub.tx_hash
),                                                                    
-- 3. Classify CoinJoin transactions
classified AS (
    SELECT
        tx.month,
        tx.tx_hash,
        tx.input_value,
        tx.output_value,
        tx.output_count,
        tx.input_count,
        COALESCE(d.has_dup, 0)                               AS has_dup,
        CASE
            WHEN tx.output_count > 2
             AND tx.output_value <= tx.input_value
             AND COALESCE(d.has_dup, 0) = 1                  THEN 1
            ELSE 0
        END                                                  AS is_coinjoin
    FROM tx
    LEFT JOIN dup_outputs d
           ON tx.tx_hash = d.tx_hash
),                                                                    
-- 4. Monthly aggregation
monthly AS (
    SELECT
        month,
        COUNT(*)                                                    AS total_tx,
        SUM(is_coinjoin)                                            AS coinjoin_tx,
        SUM(input_count)                                            AS total_inputs,
        SUM(output_count)                                           AS total_outputs,
        SUM(CASE WHEN is_coinjoin = 1 THEN input_count  ELSE 0 END) AS cj_inputs,
        SUM(CASE WHEN is_coinjoin = 1 THEN output_count ELSE 0 END) AS cj_outputs,
        SUM(input_value)                                            AS total_volume,
        SUM(CASE WHEN is_coinjoin = 1 THEN input_value ELSE 0 END)  AS cj_volume
    FROM classified
    GROUP BY month
)
-- 5. Compute required percentages
SELECT
    month,
    ROUND(coinjoin_tx::FLOAT / NULLIF(total_tx, 0) * 100, 4)                    AS pct_coinjoin_transactions,
    ROUND( ( (cj_inputs::FLOAT / NULLIF(total_inputs, 0)) + 
             (cj_outputs::FLOAT / NULLIF(total_outputs, 0)) ) / 2 * 100 , 4)    AS pct_coinjoin_utxos,
    ROUND(cj_volume::FLOAT / NULLIF(total_volume, 0) * 100, 4)                  AS pct_coinjoin_volume
FROM monthly
ORDER BY month;
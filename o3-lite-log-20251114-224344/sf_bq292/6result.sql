WITH btc_tx AS (  -- all non-coinbase BTC transactions from Jul-2023 onward
    SELECT
        t."hash"                                    AS tx_hash,
        t."block_timestamp_month"                   AS month,           -- already a DATE truncated to month
        t."input_value"::FLOAT                      AS input_value,
        t."output_value"::FLOAT                     AS output_value,
        t."output_count"::INT                       AS output_count,
        COALESCE(ARRAY_SIZE(TRY_PARSE_JSON(t."inputs")),0) AS input_count
    FROM CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS t
    WHERE t."block_timestamp_month" >= DATE '2023-07-01'
      AND t."is_coinbase" = FALSE
),
value_counts AS (   -- how many outputs of each value per transaction
    SELECT
        o."transaction_hash"            AS tx_hash,
        o."value"::FLOAT                AS out_value,
        COUNT(*)                        AS value_cnt
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS o
    JOIN btc_tx bt                      -- limit to the tx set we study
      ON bt.tx_hash = o."transaction_hash"
    GROUP BY o."transaction_hash", o."value"
),
dup_outputs AS (    -- flag txs that have ≥2 identical-value outputs
    SELECT
        tx_hash,
        MAX(CASE WHEN value_cnt >= 2 THEN 1 ELSE 0 END) AS has_identical_value_outputs
    FROM value_counts
    GROUP BY tx_hash
),
tx_labeled AS (     -- label each tx as CoinJoin / non-CoinJoin
    SELECT
        bt.month,
        bt.tx_hash,
        bt.input_value,
        bt.output_value,
        bt.input_count,
        bt.output_count,
        CASE 
            WHEN bt.output_count > 2
                 AND bt.output_value <= bt.input_value
                 AND COALESCE(do.has_identical_value_outputs,0) = 1
            THEN 1 ELSE 0
        END AS is_coinjoin
    FROM btc_tx bt
    LEFT JOIN dup_outputs do
           ON bt.tx_hash = do.tx_hash
),
monthly AS (        -- aggregate monthly metrics
    SELECT
        month,
        COUNT(*)                                            AS total_txs,
        SUM(is_coinjoin)                                    AS coinjoin_txs,
        SUM(input_count + output_count)                     AS total_utxos,
        SUM(CASE WHEN is_coinjoin = 1 
                 THEN (input_count + output_count) END)     AS coinjoin_utxos,
        SUM(input_value)                                    AS total_volume,
        SUM(CASE WHEN is_coinjoin = 1 
                 THEN input_value END)                      AS coinjoin_volume
    FROM tx_labeled
    GROUP BY month
)
SELECT
    month,
    ROUND(coinjoin_txs   * 100.0 / NULLIF(total_txs,0),     4) AS "coinjoin_transactions_pct",
    ROUND(coinjoin_utxos * 100.0 / NULLIF(total_utxos,0),   4) AS "coinjoin_utxos_pct",
    ROUND(coinjoin_volume* 100.0 / NULLIF(total_volume,0),  4) AS "coinjoin_volume_pct"
FROM monthly
ORDER BY month;
WITH tx_2021 AS (        -- all Bitcoin transactions in 2021
    SELECT
        "hash"                                              AS tx_hash,
        "block_timestamp_month",
        EXTRACT(month FROM "block_timestamp_month")         AS month_num,
        CAST("input_value"  AS DOUBLE)                      AS input_value,
        CAST("output_value" AS DOUBLE)                      AS output_value,
        "input_count",
        "output_count"
    FROM CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS
    WHERE EXTRACT(year FROM "block_timestamp_month") = 2021
),

/* Transactions that have at least one output value appearing
   at least twice (multiple equal-value outputs) */
equal_value_txs AS (
    SELECT DISTINCT "transaction_hash" AS tx_hash
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS
    GROUP BY "transaction_hash", "value"
    HAVING COUNT(*) >= 2
),

/* Apply CoinJoin definition */
coinjoin_txs AS (
    SELECT t.*
    FROM tx_2021        t
    JOIN equal_value_txs ev
      ON ev.tx_hash = t.tx_hash
    WHERE t."output_count" > 2
      AND t.output_value <= t.input_value
),

/* Monthly aggregates for all 2021 transactions */
monthly_all AS (
    SELECT
        month_num                                                     AS month,
        COUNT(*)                                                      AS total_tx,
        SUM("input_count")                                            AS total_inputs,
        SUM("output_count")                                           AS total_outputs,
        SUM(output_value)                                             AS total_volume
    FROM tx_2021
    GROUP BY month_num
),

/* Monthly aggregates for CoinJoin transactions */
monthly_cj AS (
    SELECT
        month_num                                                     AS month,
        COUNT(*)                                                      AS cj_tx,
        SUM("input_count")                                            AS cj_inputs,
        SUM("output_count")                                           AS cj_outputs,
        SUM(output_value)                                             AS cj_volume
    FROM coinjoin_txs
    GROUP BY month_num
),

/* Combine and compute percentages */
monthly_stats AS (
    SELECT
        a.month,
        COALESCE(c.cj_tx,      0)                       AS cj_tx,
        a.total_tx,
        COALESCE(c.cj_inputs,  0)                       AS cj_inputs,
        a.total_inputs,
        COALESCE(c.cj_outputs, 0)                       AS cj_outputs,
        a.total_outputs,
        COALESCE(c.cj_volume,  0)                       AS cj_volume,
        a.total_volume
    FROM monthly_all a
    LEFT JOIN monthly_cj c USING (month)
),

monthly_percentages AS (
    SELECT
        month,
        ROUND(100.0 * cj_tx      / NULLIF(total_tx,      0), 1)                          AS tx_pct,
        ROUND(
            100.0 * (
                CAST(cj_inputs  AS DOUBLE) / NULLIF(total_inputs,  0) +
                CAST(cj_outputs AS DOUBLE) / NULLIF(total_outputs, 0)
            ) / 2, 1)                                                                     AS utxo_pct,
        ROUND(100.0 * cj_volume  / NULLIF(total_volume, 0), 1)                            AS volume_pct
    FROM monthly_stats
)

-- return the month in 2021 with the highest CoinJoin volume share
SELECT
    month                               AS "month",            -- 1=Jan … 12=Dec
    tx_pct                              AS "coinjoin_tx_pct",
    utxo_pct                            AS "coinjoin_utxo_pct",
    volume_pct                          AS "coinjoin_volume_pct"
FROM monthly_percentages
ORDER BY volume_pct DESC
LIMIT 1;
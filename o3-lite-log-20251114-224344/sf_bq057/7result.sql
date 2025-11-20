WITH equal_value_tx AS (
    /* 1.  Find every transaction that has at least two outputs
          with the exact same value                                    */
    SELECT  "transaction_hash"
    FROM    CRYPTO.CRYPTO_BITCOIN.OUTPUTS
    GROUP BY "transaction_hash","value"
    HAVING  COUNT(*) >= 2
), coinjoin_tx AS (
    /* 2.  One row per transaction that passed the “equal value” test   */
    SELECT DISTINCT "transaction_hash"
    FROM   equal_value_tx
), tx_2021 AS (
    /* 3.  2021 Bitcoin transactions together with a CoinJoin flag      */
    SELECT
        DATE_PART('month', t."block_timestamp_month")            AS month_num,
        t."hash"                                                 AS tx_hash,
        t."input_value",
        t."output_value",
        t."input_count",
        t."output_count",
        CASE
            WHEN  t."output_count" > 2
               AND t."input_value" IS NOT NULL
               AND t."output_value" <= t."input_value"
               AND cj."transaction_hash" IS NOT NULL
            THEN 1 ELSE 0
        END                                                      AS is_coinjoin
    FROM   CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS  t
    LEFT JOIN coinjoin_tx  cj
           ON cj."transaction_hash" = t."hash"
    WHERE  DATE_PART('year', t."block_timestamp_month") = 2021
), monthly AS (
    /* 4.  Aggregate monthly statistics                                */
    SELECT
        month_num,
        COUNT(*)                                                   AS total_tx,
        SUM(is_coinjoin)                                           AS coinjoin_tx,
        SUM(t."input_count")                                       AS total_inputs,
        SUM(t."output_count")                                      AS total_outputs,
        SUM(CASE WHEN is_coinjoin = 1 THEN t."input_count"  ELSE 0 END) AS coinjoin_inputs,
        SUM(CASE WHEN is_coinjoin = 1 THEN t."output_count" ELSE 0 END) AS coinjoin_outputs,
        SUM(t."output_value")                                      AS total_volume,
        SUM(CASE WHEN is_coinjoin = 1 THEN t."output_value" ELSE 0 END) AS coinjoin_volume
    FROM   tx_2021 t
    GROUP BY month_num
), ranked AS (
    /* 5.  Compute percentages and rank months by CoinJoin volume share */
    SELECT
        month_num,
        ROUND(coinjoin_tx * 100.0 / NULLIF(total_tx,0), 1)                     AS pct_transactions_coinjoin,
        ROUND(((coinjoin_inputs * 100.0 / NULLIF(total_inputs,0)) +
               (coinjoin_outputs * 100.0 / NULLIF(total_outputs,0))) / 2, 1)   AS pct_utxos_coinjoin,
        ROUND(coinjoin_volume * 100.0 / NULLIF(total_volume,0), 1)             AS pct_volume_coinjoin,
        ROW_NUMBER() OVER (ORDER BY coinjoin_volume / NULLIF(total_volume,0) DESC) AS rn
    FROM   monthly
)
SELECT
    month_num                                        AS month,
    pct_transactions_coinjoin,
    pct_utxos_coinjoin,
    pct_volume_coinjoin
FROM   ranked
WHERE  rn = 1;
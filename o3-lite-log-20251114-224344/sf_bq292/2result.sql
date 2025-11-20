/*  CoinJoin activity on the Bitcoin network (since 2023-07)                  */
/*  A CoinJoin transaction is defined as:                                     */
/*    1. more than 2 outputs                                                  */
/*    2. total "output_value" <= "input_value" (non-negative fee)             */
/*    3. at least two outputs that share the exact same value                 */
/*  For every month (from 2023-07 onward) we return:                          */
/*    • pct_coinjoin_transactions – share of total txs that are CoinJoins     */
/*    • pct_utxos_in_coinjoins   – share of UTXOs (inputs+outputs) in CJ txs  */
/*    • pct_coinjoin_volume      – share of total input value in CJ txs       */

WITH txs AS (   -- all non-coinbase BTC transactions from 2023-07 onward
    SELECT
        "block_timestamp_month",
        "hash"                                                              AS tx_hash,
        "input_value",
        "output_value",
        "output_count",
        ARRAY_SIZE("inputs")                                                AS input_cnt
    FROM CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS
    WHERE "block_timestamp_month" >= DATE '2023-07-01'
      AND "is_coinbase" = FALSE
),

/* Transactions that have at least one output value appearing
   more than once (duplicate output amounts) */
dup_value_tx AS (
    SELECT DISTINCT o."transaction_hash"
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS o
    JOIN txs t
      ON t.tx_hash = o."transaction_hash"
    GROUP BY o."transaction_hash", o."value"
    HAVING COUNT(*) > 1
),

/* CoinJoin classified transactions */
coinjoin_txs AS (
    SELECT t.*
    FROM txs t
    JOIN dup_value_tx d
      ON d."transaction_hash" = t.tx_hash
    WHERE t."output_count" > 2
      AND t."output_value" <= t."input_value"
),

/* Monthly network-wide totals (all non-coinbase txs) */
monthly_totals AS (
    SELECT
        "block_timestamp_month"                             AS month,
        COUNT(*)                                            AS total_txs,
        SUM(input_cnt)                                      AS total_input_utxos,
        SUM("output_count")                                 AS total_output_utxos,
        SUM("input_value")                                  AS total_volume
    FROM txs
    GROUP BY "block_timestamp_month"
),

/* Monthly CoinJoin aggregates */
coinjoin_monthly AS (
    SELECT
        "block_timestamp_month"                             AS month,
        COUNT(*)                                            AS coinjoin_txs,
        SUM(input_cnt)                                      AS cj_input_utxos,
        SUM("output_count")                                 AS cj_output_utxos,
        SUM("input_value")                                  AS cj_volume
    FROM coinjoin_txs
    GROUP BY "block_timestamp_month"
)

/* Final percentage calculations */
SELECT
    m.month,
    ROUND(100.0 * COALESCE(cj.coinjoin_txs, 0)             / m.total_txs,                              4) AS pct_coinjoin_transactions,
    ROUND(
        100.0 * COALESCE(cj.cj_input_utxos + cj.cj_output_utxos, 0)
               / NULLIF(m.total_input_utxos + m.total_output_utxos, 0),
        4)                                                                                            AS pct_utxos_in_coinjoins,
    ROUND(100.0 * COALESCE(cj.cj_volume, 0)                / NULLIF(m.total_volume, 0),               4) AS pct_coinjoin_volume
FROM monthly_totals m
LEFT JOIN coinjoin_monthly cj
       ON m.month = cj.month
ORDER BY m.month;
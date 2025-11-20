WITH
/* 1. Bitcoin outputs that belong to transactions mined in 2021 */
outputs_2021 AS (
    SELECT
        "transaction_hash"                      AS TRANSACTION_HASH,
        CAST("value" AS NUMBER)                 AS VALUE_NUM
    FROM CRYPTO.CRYPTO_BITCOIN."OUTPUTS"
    WHERE "block_timestamp" >= 1609459200000000   -- 2021-01-01 00:00:00 UTC
      AND "block_timestamp" <  1640995200000000   -- 2022-01-01 00:00:00 UTC
),

/* 2. Identify transactions that have >2 outputs AND at least two outputs of identical value */
duplicate_value_txs AS (
    SELECT
        TRANSACTION_HASH
    FROM (
        SELECT
            TRANSACTION_HASH,
            COUNT(*)                  AS TOTAL_OUTS,
            COUNT(DISTINCT VALUE_NUM) AS DISTINCT_VALS
        FROM outputs_2021
        GROUP BY TRANSACTION_HASH
    )
    WHERE TOTAL_OUTS > 2
      AND DISTINCT_VALS < TOTAL_OUTS          -- ⇒ some values are repeated
),

/* 3. All Bitcoin transactions in 2021 with value data */
tx_2021 AS (
    SELECT
        "hash"                       AS TRANSACTION_HASH,
        "block_timestamp_month"      AS MONTH_DT,          -- DATE (1st of month)
        "input_count"                AS INPUT_COUNT,
        "output_count"               AS OUTPUT_COUNT,
        "input_value"                AS INPUT_VALUE,
        "output_value"               AS OUTPUT_VALUE
    FROM CRYPTO.CRYPTO_BITCOIN."TRANSACTIONS"
    WHERE "block_timestamp" >= 1609459200000000
      AND "block_timestamp" <  1640995200000000
      AND "input_value"  IS NOT NULL
      AND "output_value" IS NOT NULL
),

/* 4. Flag CoinJoin transactions using all three criteria */
tx_flagged AS (
    SELECT
        MONTH_DT,
        INPUT_COUNT,
        OUTPUT_COUNT,
        INPUT_VALUE,
        OUTPUT_VALUE,
        CASE
            WHEN OUTPUT_COUNT > 2
             AND OUTPUT_VALUE <= INPUT_VALUE
             AND dj.TRANSACTION_HASH IS NOT NULL
            THEN 1 ELSE 0
        END AS IS_COINJOIN
    FROM tx_2021 t
    LEFT JOIN duplicate_value_txs dj
           ON t.TRANSACTION_HASH = dj.TRANSACTION_HASH
),

/* 5. Aggregate monthly totals and CoinJoin subtotals */
monthly AS (
    SELECT
        MONTH_DT,
        COUNT(*)                                    AS TOTAL_TXS,
        SUM(INPUT_COUNT)                            AS TOTAL_INPUTS,
        SUM(OUTPUT_COUNT)                           AS TOTAL_OUTPUTS,
        SUM(OUTPUT_VALUE)                           AS TOTAL_VOLUME,
        SUM(IS_COINJOIN)                            AS CJ_TXS,
        SUM(CASE WHEN IS_COINJOIN = 1 THEN INPUT_COUNT  END) AS CJ_INPUTS,
        SUM(CASE WHEN IS_COINJOIN = 1 THEN OUTPUT_COUNT END) AS CJ_OUTPUTS,
        SUM(CASE WHEN IS_COINJOIN = 1 THEN OUTPUT_VALUE END) AS CJ_VOLUME
    FROM tx_flagged
    GROUP BY MONTH_DT
),

/* 6. Calculate required percentages */
metrics AS (
    SELECT
        EXTRACT(MONTH FROM MONTH_DT)                               AS MONTH_NUMBER,
        ROUND(CJ_TXS    * 100.0 / NULLIF(TOTAL_TXS   ,0), 1)       AS PCT_TRANSACTIONS,
        ROUND(((CJ_INPUTS * 100.0 / NULLIF(TOTAL_INPUTS ,0)) +
               (CJ_OUTPUTS* 100.0 / NULLIF(TOTAL_OUTPUTS,0))) / 2, 1) AS PCT_UTXOS,
        ROUND(CJ_VOLUME * 100.0 / NULLIF(TOTAL_VOLUME,0), 1)       AS PCT_VOLUME
    FROM monthly
)

/* 7. Return the month in 2021 with the highest percentage of volume in CoinJoin txs */
SELECT
    MONTH_NUMBER                                 AS month_with_highest_coinjoin_volume,
    PCT_TRANSACTIONS,                            -- % of all transactions that were CoinJoins
    PCT_UTXOS,                                   -- average % of UTXOs involved
    PCT_VOLUME                                   -- % of total BTC volume in CoinJoins
FROM metrics
ORDER BY PCT_VOLUME DESC
LIMIT 1;
WITH
/* 1. Identify 2021 transactions whose outputs include >2 outputs
      and contain at least two outputs with identical values          */
tx_with_equal_outputs AS (
    SELECT
        o."transaction_hash"
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS AS o
    WHERE o."block_timestamp" >= 1609459200000000          -- 2021-01-01
      AND o."block_timestamp" <  1640995200000000          -- 2022-01-01
    GROUP BY o."transaction_hash"
    HAVING COUNT(*) > 2                                    -- more than two outputs
       AND COUNT(DISTINCT o."value") < COUNT(*)            -- at least one value repeated
),

/* 2. CoinJoin transactions = candidate set + extra rules             */
coinjoin_tx AS (
    SELECT t.*
    FROM CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS AS t
    JOIN tx_with_equal_outputs d
      ON d."transaction_hash" = t."hash"                   -- assume 'hash' is tx id in TRANSACTIONS
    WHERE t."block_timestamp" >= 1609459200000000
      AND t."block_timestamp" <  1640995200000000
      AND t."output_count" > 2
      AND t."output_value" <= t."input_value"
),

/* 3. Aggregate CoinJoin metrics by month                              */
cj_month AS (
    SELECT
        TO_NUMBER(TO_CHAR(
            DATE_TRUNC('month',
                TO_TIMESTAMP_NTZ(t."block_timestamp"/1e6)), 'MM'))   AS month_num,
        COUNT(*)                                 AS cj_tx_cnt,
        SUM(COALESCE(t."input_count", 0))        AS cj_in_cnt,
        SUM(COALESCE(t."output_count", 0))       AS cj_out_cnt,
        SUM(COALESCE(t."output_value", 0))       AS cj_out_val
    FROM coinjoin_tx t
    GROUP BY month_num
),

/* 4. Aggregate ALL Bitcoin transactions in 2021 by month              */
all_month AS (
    SELECT
        TO_NUMBER(TO_CHAR(
            DATE_TRUNC('month',
                TO_TIMESTAMP_NTZ(t."block_timestamp"/1e6)), 'MM'))   AS month_num,
        COUNT(*)                                 AS all_tx_cnt,
        SUM(COALESCE(t."input_count", 0))        AS all_in_cnt,
        SUM(COALESCE(t."output_count", 0))       AS all_out_cnt,
        SUM(COALESCE(t."output_value", 0))       AS all_out_val
    FROM CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS t
    WHERE t."block_timestamp" >= 1609459200000000
      AND t."block_timestamp" <  1640995200000000
    GROUP BY month_num
),

/* 5. Combine CoinJoin and total metrics, compute percentages          */
metrics AS (
    SELECT
        a.month_num,
        COALESCE(cj.cj_tx_cnt, 0)                    AS cj_tx_cnt,
        a.all_tx_cnt,
        COALESCE(cj.cj_in_cnt, 0)                    AS cj_in_cnt,
        a.all_in_cnt,
        COALESCE(cj.cj_out_cnt, 0)                   AS cj_out_cnt,
        a.all_out_cnt,
        COALESCE(cj.cj_out_val, 0)                   AS cj_out_val,
        a.all_out_val,
        100.0 * COALESCE(cj.cj_tx_cnt, 0) / NULLIF(a.all_tx_cnt, 0)                AS pct_tx,
        ( (100.0 * COALESCE(cj.cj_in_cnt, 0)  / NULLIF(a.all_in_cnt,  0))
        + (100.0 * COALESCE(cj.cj_out_cnt, 0) / NULLIF(a.all_out_cnt, 0)) ) / 2    AS pct_utxo,
        100.0 * COALESCE(cj.cj_out_val, 0) / NULLIF(a.all_out_val, 0)              AS pct_volume
    FROM all_month a
    LEFT JOIN cj_month cj
           ON a.month_num = cj.month_num
)

/* 6. Pick the month with the highest CoinJoin volume share            */
SELECT
    month_num                                       AS month,
    ROUND(pct_tx,     1) AS pct_coinjoin_tx,
    ROUND(pct_utxo,   1) AS pct_coinjoin_utxo,
    ROUND(pct_volume, 1) AS pct_coinjoin_volume
FROM metrics
ORDER BY pct_volume DESC
LIMIT 1;
WITH duplicate_outputs AS (             -- transactions that have ≥2 outputs of the same value
    SELECT 
        "transaction_hash"
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS
    GROUP BY "transaction_hash"
    HAVING COUNT(*) > COUNT(DISTINCT "value")           -- at least one duplicate output value
),  

tx_2021 AS (                          -- 2021 transactions, flag CoinJoin
    SELECT
        t."hash"                                            AS tx_hash,
        t."block_timestamp_month",
        t."input_value",
        t."output_value",
        t."input_count",
        t."output_count",
        CASE
            WHEN t."output_count" > 2                        -- more than 2 outputs
                 AND t."output_value" <= t."input_value"     -- no over-spend
                 AND d."transaction_hash" IS NOT NULL        -- duplicated output values exist
            THEN 1 ELSE 0
        END AS is_coinjoin
    FROM CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS t
    LEFT JOIN duplicate_outputs d
           ON t."hash" = d."transaction_hash"
    WHERE EXTRACT(year FROM t."block_timestamp_month") = 2021
      AND t."input_value" IS NOT NULL                        -- exclude coinbase txs
),  

monthly_totals AS (                   -- totals and CoinJoin subtotals per month
    SELECT
        EXTRACT(month FROM "block_timestamp_month")                      AS month_num,
        COUNT(*)                                                         AS total_txns,
        SUM(is_coinjoin)                                                 AS cj_txns,
        SUM("input_count")                                               AS total_inputs,
        SUM("output_count")                                              AS total_outputs,
        SUM(CASE WHEN is_coinjoin = 1 THEN "input_count"  END)           AS cj_inputs,
        SUM(CASE WHEN is_coinjoin = 1 THEN "output_count" END)           AS cj_outputs,
        SUM("output_value")                                              AS total_output_val,
        SUM(CASE WHEN is_coinjoin = 1 THEN "output_value" END)           AS cj_output_val
    FROM tx_2021
    GROUP BY EXTRACT(month FROM "block_timestamp_month")
),  

metrics AS (                           -- compute requested percentages
    SELECT
        month_num                                                    AS month,
        ROUND(100.0 * cj_txns / NULLIF(total_txns, 0), 1)            AS pct_txns_coinjoin,
        ROUND(100.0 * ( (cj_inputs / NULLIF(total_inputs, 0) + 
                         cj_outputs/ NULLIF(total_outputs,0)) / 2 ), 1) AS pct_utxos_coinjoin,
        ROUND(100.0 * cj_output_val / NULLIF(total_output_val,0), 1) AS pct_volume_coinjoin
    FROM monthly_totals
)

SELECT 
    month                               AS month_number,
    pct_txns_coinjoin,
    pct_utxos_coinjoin,
    pct_volume_coinjoin
FROM metrics
ORDER BY pct_volume_coinjoin DESC
LIMIT 1;
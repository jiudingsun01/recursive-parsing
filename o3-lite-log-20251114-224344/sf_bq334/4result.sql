WITH
/* 1. Yearly average value per individual output (merged inputs/outputs method – only output records kept) */
outputs_yearly AS (
    SELECT
        TO_CHAR(TO_TIMESTAMP("block_timestamp" / 1000000), 'YYYY')      AS "year",
        AVG(CAST("value" AS FLOAT))                                     AS "avg_output_value"
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS
    GROUP BY "year"
),

/* 2. Yearly average of total output_value per transaction (transactions table method) */
transactions_yearly AS (
    SELECT
        TO_CHAR("block_timestamp_month", 'YYYY')                        AS "year",
        AVG(CAST("output_value" AS FLOAT))                              AS "avg_tx_output_value"
    FROM CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS
    GROUP BY "year"
)

/* 3. Difference between the two methods (only years present in both) */
SELECT
    o."year",
    ROUND(o."avg_output_value" - t."avg_tx_output_value", 4)            AS "output_minus_tx_avg_diff"
FROM outputs_yearly            AS o
JOIN transactions_yearly       AS t
  ON o."year" = t."year"
ORDER BY o."year";
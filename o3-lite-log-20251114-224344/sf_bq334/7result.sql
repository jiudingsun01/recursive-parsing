/*------------------------------------------------------------
  Annual difference in Bitcoin output-value averages
  Method 1 : “Merged” records   → CRYPTO.CRYPTO_BITCOIN.OUTPUTS
  Method 2 : Transactions table → CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS
  Difference = (Method-1 average) – (Method-2 average)
--------------------------------------------------------------*/
WITH merged_outputs AS (
    SELECT
        YEAR( TO_TIMESTAMP("block_timestamp" / 1000000) )     AS "year",
        AVG("value")                                          AS "merged_outputs_avg"
    FROM CRYPTO.CRYPTO_BITCOIN."OUTPUTS"
    GROUP BY 1
),
tx_outputs AS (
    SELECT
        YEAR("block_timestamp_month")                         AS "year",
        AVG("output_value")                                   AS "transactions_avg"
    FROM CRYPTO.CRYPTO_BITCOIN."TRANSACTIONS"
    GROUP BY 1
)

SELECT
    mo."year",
    ROUND(mo."merged_outputs_avg", 4)     AS "merged_outputs_avg",
    ROUND(tx."transactions_avg", 4)       AS "transactions_avg",
    ROUND(mo."merged_outputs_avg" - tx."transactions_avg", 4) AS "difference"
FROM merged_outputs mo
JOIN tx_outputs   tx
  ON mo."year" = tx."year"
ORDER BY mo."year";
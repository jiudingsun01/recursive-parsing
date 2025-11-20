WITH merged_outputs AS (
    SELECT 
        DATE_TRUNC('YEAR', TO_TIMESTAMP("block_timestamp" / 1000000))              AS "year",
        AVG("value")                                                               AS "avg_value_merged"
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS
    GROUP BY 1
), 
tx_outputs AS (
    SELECT 
        DATE_TRUNC('YEAR', TO_TIMESTAMP("block_timestamp" / 1000000))              AS "year",
        AVG("output_value")                                                        AS "avg_value_tx"
    FROM CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS
    GROUP BY 1
)
SELECT 
    mo."year",
    ROUND(mo."avg_value_merged" - tx."avg_value_tx", 4)                            AS "difference"
FROM merged_outputs mo
JOIN tx_outputs  tx
  ON mo."year" = tx."year"
ORDER BY mo."year";
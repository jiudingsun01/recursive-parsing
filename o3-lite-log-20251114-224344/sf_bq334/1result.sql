WITH
/* Yearly average calculated from the merged input/output records
   (using only the OUTPUTS table and keeping output rows) */
OUTPUT_YEARLY AS (
    SELECT
        EXTRACT(YEAR FROM TO_TIMESTAMP_NTZ("block_timestamp", 6))      AS "YEAR",
        AVG("value")                                                   AS "MERGED_OUTPUTS_AVG"
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS
    GROUP BY EXTRACT(YEAR FROM TO_TIMESTAMP_NTZ("block_timestamp", 6))
),

/* Yearly average taken directly from the TRANSACTIONS table */
TX_YEARLY AS (
    SELECT
        EXTRACT(YEAR FROM TO_TIMESTAMP_NTZ("block_timestamp", 6))      AS "YEAR",
        AVG("output_value")                                            AS "TRANSACTIONS_AVG"
    FROM CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS
    GROUP BY EXTRACT(YEAR FROM TO_TIMESTAMP_NTZ("block_timestamp", 6))
)

/* Return only the years that exist in both methods and the difference */
SELECT
    o."YEAR",
    ROUND(o."MERGED_OUTPUTS_AVG", 4)        AS "MERGED_OUTPUTS_AVG",
    ROUND(t."TRANSACTIONS_AVG", 4)          AS "TRANSACTIONS_AVG",
    ROUND(o."MERGED_OUTPUTS_AVG" - t."TRANSACTIONS_AVG", 4) AS "DIFFERENCE"
FROM OUTPUT_YEARLY o
JOIN TX_YEARLY t
  ON o."YEAR" = t."YEAR"
ORDER BY o."YEAR";
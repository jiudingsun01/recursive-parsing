WITH merged_outputs_yearly AS (
    /* Method 1: “Merged input/output records”
       – here, only OUTPUTS are kept after the (hypothetical) merge,
       so we simply aggregate the OUTPUTS table                */
    SELECT
        DATE_PART('year', TO_TIMESTAMP("block_timestamp" / 1000000))  AS "year",
        AVG("value")                                                  AS "avg_merged_outputs"
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS
    GROUP BY 1
),

transactions_yearly AS (
    /* Method 2: Directly use TRANSACTIONS table */
    SELECT
        DATE_PART('year', TO_TIMESTAMP("block_timestamp" / 1000000))  AS "year",
        AVG("output_value")                                           AS "avg_tx_outputs"
    FROM CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS
    GROUP BY 1
)

SELECT
    m."year",
    ROUND(m."avg_merged_outputs", 4)        AS "merged_outputs_avg",
    ROUND(t."avg_tx_outputs", 4)            AS "transactions_outputs_avg",
    ROUND(m."avg_merged_outputs"
          - t."avg_tx_outputs", 4)          AS "difference"
FROM merged_outputs_yearly  AS m
JOIN transactions_yearly    AS t
  ON m."year" = t."year"                 -- keep only years present in both methods
ORDER BY m."year";
WITH
/* Yearly averages from the merged inputs/outputs approach
   (only OUTPUTS rows are kept after the merge) */
"outputs_yearly" AS (
    SELECT
        EXTRACT(year FROM TO_TIMESTAMP("block_timestamp" / 1000000))     AS "year",
        AVG("value")                                                     AS "avg_value"
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS
    GROUP BY 1
),

/* Yearly averages taken directly from the TRANSACTIONS table */
"transactions_yearly" AS (
    SELECT
        EXTRACT(year FROM "block_timestamp_month") AS "year",
        AVG("output_value")                         AS "avg_output_value"
    FROM CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS
    WHERE "block_timestamp_month" IS NOT NULL
    GROUP BY 1
)

/* Join the two methods and compute the difference */
SELECT
    o."year",
    ROUND(o."avg_value",          4) AS "merged_outputs_avg",
    ROUND(t."avg_output_value",   4) AS "transactions_avg",
    ROUND(o."avg_value" - t."avg_output_value", 4) AS "difference"
FROM "outputs_yearly"      o
JOIN "transactions_yearly" t
  ON o."year" = t."year"
ORDER BY o."year";
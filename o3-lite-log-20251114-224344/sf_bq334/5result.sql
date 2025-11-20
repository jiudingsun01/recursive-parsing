/*--------------------------------------------------------------------
  Annual differences in Bitcoin output-value averages
  ‑ Merged INPUTS/OUTPUTS method   : use OUTPUTS table (only “output” rows exist)
  ‑ Transactions-table method      : use TRANSACTIONS table
  ‑ Difference                     : merged average – transactions average
--------------------------------------------------------------------*/
WITH MERGED_OUTPUTS AS (
    SELECT
        EXTRACT(year FROM TO_TIMESTAMP("block_timestamp" / 1000000)) AS "YEAR",
        AVG("value") AS "MERGED_OUTPUTS_AVG"
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS
    GROUP BY 1
),
TX_OUTPUTS AS (
    SELECT
        EXTRACT(year FROM "block_timestamp_month") AS "YEAR",
        AVG("output_value") AS "TX_OUTPUTS_AVG"
    FROM CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS
    GROUP BY 1
)
SELECT
    m."YEAR",
    ROUND(m."MERGED_OUTPUTS_AVG", 4)  AS "MERGED_OUTPUTS_AVG",
    ROUND(t."TX_OUTPUTS_AVG", 4)      AS "TX_OUTPUTS_AVG",
    ROUND(m."MERGED_OUTPUTS_AVG" - t."TX_OUTPUTS_AVG", 4) AS "DIFFERENCE"
FROM MERGED_OUTPUTS m
JOIN TX_OUTPUTS  t
  ON m."YEAR" = t."YEAR"
ORDER BY m."YEAR";
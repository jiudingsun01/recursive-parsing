/* ------------------------------------------------------------------
   Monthly CoinJoin analytics for Bitcoin (from July-2023 onward)
   (1) % of transactions that are CoinJoins
   (2) % of UTXOs (outputs) involved in CoinJoins
   (3) % of total transacted volume (input value) in CoinJoins
-------------------------------------------------------------------*/
WITH

/* Aggregate OUTPUTS to get per-transaction stats & duplicate-value flag */
outputs_agg AS (
    SELECT
        "transaction_hash",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("block_timestamp" / 1000000))  AS "month",
        COUNT(*)                                                            AS "output_count",
        SUM("value")                                                        AS "output_value",
        CASE WHEN COUNT(*) > COUNT(DISTINCT "value") THEN 1 ELSE 0 END      AS "has_duplicate_values"
    FROM CRYPTO.CRYPTO_BITCOIN."OUTPUTS"
    WHERE TO_TIMESTAMP_NTZ("block_timestamp" / 1000000) >= '2023-07-01'
    GROUP BY "transaction_hash",
             DATE_TRUNC('month', TO_TIMESTAMP_NTZ("block_timestamp" / 1000000))
),

/* Aggregate INPUTS to get per-transaction total input value */
inputs_agg AS (
    SELECT
        "transaction_hash",
        SUM("value") AS "input_value"
    FROM CRYPTO.CRYPTO_BITCOIN."INPUTS"
    WHERE TO_TIMESTAMP_NTZ("block_timestamp" / 1000000) >= '2023-07-01'
    GROUP BY "transaction_hash"
),

/* Join inputs & outputs to classify CoinJoin transactions */
classified AS (
    SELECT
        o."month",
        o."transaction_hash",
        o."output_count",
        o."output_value",
        i."input_value",
        CASE
            WHEN o."output_count" > 2
                 AND i."input_value" IS NOT NULL          -- exclude coinbase (no inputs)
                 AND o."output_value" <= i."input_value"  -- spends do not create value
                 AND o."has_duplicate_values" = 1         -- ≥2 identical output amounts
            THEN 1 ELSE 0
        END AS "is_coinjoin"
    FROM outputs_agg o
    LEFT JOIN inputs_agg i
           ON o."transaction_hash" = i."transaction_hash"
)

/* Final monthly metrics */
SELECT
    "month",
    ROUND( SUM("is_coinjoin") * 100.0 / COUNT(*), 4 )                                     AS "pct_coinjoin_transactions",
    ROUND( SUM( CASE WHEN "is_coinjoin" = 1 THEN "output_count" END ) * 100.0
           / NULLIF( SUM("output_count"), 0 ),                                            4 ) AS "pct_coinjoin_utxos",
    ROUND( SUM( CASE WHEN "is_coinjoin" = 1 THEN "input_value" END ) * 100.0
           / NULLIF( SUM("input_value"), 0 ),                                             4 ) AS "pct_coinjoin_volume"
FROM classified
GROUP BY "month"
ORDER BY "month";
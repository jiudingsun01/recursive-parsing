WITH outputs_agg AS (   -- 1. aggregate OUTPUTS per transaction
    SELECT
        "transaction_hash",
        MIN("block_timestamp")                                   AS "block_ts",
        COUNT(*)                                                 AS "output_count",
        SUM("value")                                             AS "output_value",
        COUNT(DISTINCT "value")                                  AS "distinct_output_values"
    FROM CRYPTO.CRYPTO_BITCOIN."OUTPUTS"
    WHERE "block_timestamp" >= DATE_PART(EPOCH_MICROSECOND , TO_TIMESTAMP_NTZ('2023-07-01'))
    GROUP BY "transaction_hash"
),
inputs_agg AS (        -- 2. aggregate INPUTS per transaction
    SELECT
        "transaction_hash",
        COUNT(*)                    AS "input_count",
        SUM("value")                AS "input_value"
    FROM CRYPTO.CRYPTO_BITCOIN."INPUTS"
    WHERE "block_timestamp" >= DATE_PART(EPOCH_MICROSECOND , TO_TIMESTAMP_NTZ('2023-07-01'))
    GROUP BY "transaction_hash"
),
combined AS (          -- 3. join input / output aggregates
    SELECT
        o."transaction_hash",
        o."block_ts",
        o."output_count",
        o."output_value",
        COALESCE(i."input_count",0)  AS "input_count",
        COALESCE(i."input_value",0)  AS "input_value",
        o."distinct_output_values"
    FROM outputs_agg o
    LEFT JOIN inputs_agg i
           ON o."transaction_hash" = i."transaction_hash"
),
classified AS (        -- 4. identify CoinJoin transactions
    SELECT
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("block_ts"/1000000))        AS "MONTH",
        "transaction_hash",
        "input_count",
        "output_count",
        "input_value",
        "output_value",
        CASE 
            WHEN "output_count" > 2
                 AND "output_value" <= "input_value"
                 AND "distinct_output_values" < "output_count"
                 AND "input_count" > 0                       -- exclude coinbase-like txs
            THEN 1 ELSE 0
        END AS "is_coinjoin"
    FROM combined
),
monthly AS (           -- 5. monthly aggregates
    SELECT
        "MONTH",
        COUNT(*)                                            AS total_tx,
        SUM("is_coinjoin")                                  AS coinjoin_tx,
        SUM("input_count" + "output_count")                 AS total_utxos,
        SUM(IFF("is_coinjoin"=1, "input_count" + "output_count", 0)) AS coinjoin_utxos,
        SUM("input_value")                                  AS total_volume,
        SUM(IFF("is_coinjoin"=1, "input_value", 0))         AS coinjoin_volume
    FROM classified
    GROUP BY "MONTH"
)
SELECT
    "MONTH",
    ROUND(100 * coinjoin_tx     / NULLIF(total_tx,     0), 4) AS "PCT_COINJOIN_TRANSACTIONS",
    ROUND(100 * coinjoin_utxos  / NULLIF(total_utxos,  0), 4) AS "PCT_COINJOIN_UTXOS",
    ROUND(100 * coinjoin_volume / NULLIF(total_volume, 0), 4) AS "PCT_COINJOIN_VOLUME"
FROM monthly
ORDER BY "MONTH";
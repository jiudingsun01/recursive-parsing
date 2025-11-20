WITH dup_tx AS (  -- transactions that have ≥2 outputs with identical values
    SELECT "transaction_hash"
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS
    GROUP BY "transaction_hash"
    HAVING COUNT(*) > COUNT(DISTINCT "value")   -- at least one duplicated output value
),

tx_2021 AS (       -- all Bitcoin transactions that occurred in 2021
    SELECT
        "hash"                                          AS tx_hash,
        "block_timestamp_month",
        "input_count",
        "output_count",
        TO_DOUBLE("input_value")   AS input_value,
        TO_DOUBLE("output_value")  AS output_value
    FROM CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS
    WHERE DATE_PART('year', "block_timestamp_month") = 2021
),

coinjoin_tx AS (   -- CoinJoin transactions per the definition
    SELECT t.*
    FROM   tx_2021 t
    JOIN   dup_tx d
      ON   d."transaction_hash" = t.tx_hash
    WHERE  t."output_count" > 2
       AND t.output_value <= t.input_value
),

agg_all AS (       -- monthly totals for all transactions
    SELECT
        DATE_PART('month', "block_timestamp_month")        AS month_num,
        COUNT(*)                                           AS total_tx,
        SUM("input_count")                                 AS total_inputs,
        SUM("output_count")                                AS total_outputs,
        SUM(output_value)                                  AS total_output_value
    FROM tx_2021
    GROUP BY DATE_PART('month', "block_timestamp_month")
),

agg_cj AS (        -- monthly totals for CoinJoin transactions
    SELECT
        DATE_PART('month', "block_timestamp_month")        AS month_num,
        COUNT(*)                                           AS cj_tx,
        SUM("input_count")                                 AS cj_inputs,
        SUM("output_count")                                AS cj_outputs,
        SUM(output_value)                                  AS cj_output_value
    FROM coinjoin_tx
    GROUP BY DATE_PART('month', "block_timestamp_month")
),

combined AS (      -- merge overall and CoinJoin aggregates
    SELECT
        a.month_num,
        COALESCE(cj.cj_tx, 0)            AS cj_tx,
        a.total_tx,
        COALESCE(cj.cj_inputs, 0)        AS cj_inputs,
        a.total_inputs,
        COALESCE(cj.cj_outputs, 0)       AS cj_outputs,
        a.total_outputs,
        COALESCE(cj.cj_output_value, 0)  AS cj_output_value,
        a.total_output_value
    FROM agg_all a
    LEFT JOIN agg_cj cj
           ON a.month_num = cj.month_num
)

SELECT
    month_num                                                           AS "month",
    ROUND(100.0 * cj_tx          / NULLIF(total_tx, 0), 1)              AS "pct_transactions_coinjoin",
    ROUND(( (100.0 * cj_inputs  / NULLIF(total_inputs, 0)) +
           (100.0 * cj_outputs / NULLIF(total_outputs, 0)) ) / 2, 1)    AS "pct_utxo_coinjoin",
    ROUND(100.0 * cj_output_value / NULLIF(total_output_value, 0), 1)   AS "pct_volume_coinjoin"
FROM combined
ORDER BY (cj_output_value / NULLIF(total_output_value, 0)) DESC
LIMIT 1;
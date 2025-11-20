WITH
/* ---------- 1.  Aggregate OUTPUT information (per transaction) ---------- */
outputs_agg AS (
    SELECT
        "transaction_hash",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("block_timestamp" / 1000000)) AS "month",
        COUNT(*)                                                           AS "output_count",
        SUM("value")                                                       AS "output_value",
        /* CoinJoin requires at least two outputs with identical amounts */
        CASE WHEN COUNT(*) > COUNT(DISTINCT "value") THEN 1 ELSE 0 END     AS "has_duplicate"
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS
    WHERE "block_timestamp" >= 1688169600000000   -- 2023-07-01 UTC in µs
    GROUP BY "transaction_hash", "month"
),

/* ---------- 2.  Aggregate INPUT information (per transaction) ----------- */
inputs_agg AS (
    SELECT
        "transaction_hash",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ("block_timestamp" / 1000000)) AS "month",
        COUNT(*)                                                           AS "input_count",
        SUM("value")                                                       AS "input_value"
    FROM CRYPTO.CRYPTO_BITCOIN.INPUTS
    WHERE "block_timestamp" >= 1688169600000000
    GROUP BY "transaction_hash", "month"
),

/* ---------- 3.  Combine input & output aggregates ----------------------- */
tx AS (
    SELECT
        o."month",
        o."transaction_hash",
        o."output_count",
        o."output_value",
        COALESCE(i."input_count",  0) AS "input_count",
        COALESCE(i."input_value",  0) AS "input_value",
        o."has_duplicate"
    FROM outputs_agg o
    LEFT JOIN inputs_agg i
           ON o."transaction_hash" = i."transaction_hash"
),

/* ---------- 4.  Flag CoinJoin transactions ------------------------------ */
flagged AS (
    SELECT
        *,
        CASE
            WHEN "input_count" > 0                 -- exclude coinbase / no-input txs
                 AND "output_count" > 2
                 AND "output_value" <= "input_value"
                 AND "has_duplicate" = 1
            THEN 1 ELSE 0
        END AS is_coinjoin
    FROM tx
),

/* ---------- 5.  Monthly aggregates ------------------------------------- */
monthly AS (
    SELECT
        "month",
        COUNT(*)                                                    AS total_tx,
        SUM("input_count") + SUM("output_count")                    AS total_utxos,
        SUM("input_value")                                          AS total_volume,
        SUM(CASE WHEN is_coinjoin = 1 THEN 1 ELSE 0 END)            AS cj_tx,
        SUM(CASE WHEN is_coinjoin = 1 THEN ("input_count" + "output_count") ELSE 0 END) AS cj_utxos,
        SUM(CASE WHEN is_coinjoin = 1 THEN "input_value" ELSE 0 END)                     AS cj_volume
    FROM flagged
    GROUP BY "month"
)

/* ---------- 6.  Calculate percentages ---------------------------------- */
SELECT
    "month",
    ROUND((cj_tx     ::DOUBLE / NULLIF(total_tx    ,0)) * 100, 4) AS "pct_coinjoin_transactions",
    ROUND((cj_utxos  ::DOUBLE / NULLIF(total_utxos ,0)) * 100, 4) AS "pct_coinjoin_utxos",
    ROUND((cj_volume ::DOUBLE / NULLIF(total_volume,0)) * 100, 4) AS "pct_coinjoin_volume"
FROM monthly
ORDER BY "month";
WITH outputs_agg AS (            /* aggregate outputs for each tx (July-2023+) */
    SELECT
        o."transaction_hash",
        DATE_TRUNC(
            'month', TO_TIMESTAMP_NTZ(o."block_timestamp" / 1000000)
        )                                         AS month,
        COUNT(*)                                 AS output_cnt,
        SUM(o."value")                           AS output_val
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS o
    WHERE DATE_TRUNC(
              'month', TO_TIMESTAMP_NTZ(o."block_timestamp" / 1000000)
          ) >= DATE '2023-07-01'
    GROUP BY
        o."transaction_hash",
        DATE_TRUNC('month', TO_TIMESTAMP_NTZ(o."block_timestamp" / 1000000))
),

dup_output_tx AS (     /* txs that have ≥2 outputs with identical value */
    SELECT DISTINCT inner_q."transaction_hash"
    FROM (
        SELECT
            o."transaction_hash",
            o."value",
            COUNT(*) AS same_val_cnt
        FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS o
        WHERE DATE_TRUNC(
                  'month', TO_TIMESTAMP_NTZ(o."block_timestamp" / 1000000)
              ) >= DATE '2023-07-01'
        GROUP BY o."transaction_hash", o."value"
        HAVING COUNT(*) >= 2
    ) inner_q
),

inputs_agg AS (        /* aggregate inputs for each tx */
    SELECT
        i."transaction_hash",
        COUNT(*)       AS input_cnt,
        SUM(i."value") AS input_val
    FROM CRYPTO.CRYPTO_BITCOIN.INPUTS i
    GROUP BY i."transaction_hash"
),

tx AS (                /* combine per-tx data; drop coinbase (no inputs) */
    SELECT
        o.month,
        o."transaction_hash",
        o.output_cnt,
        o.output_val,
        ia.input_cnt,
        ia.input_val,
        CASE WHEN d."transaction_hash" IS NOT NULL THEN 1 ELSE 0 END AS has_dup_out
    FROM outputs_agg              o
    JOIN inputs_agg               ia ON ia."transaction_hash" = o."transaction_hash"
    LEFT JOIN dup_output_tx       d  ON d."transaction_hash" = o."transaction_hash"
    WHERE ia.input_cnt > 0   /* exclude coinbase */
),

coinjoin_tx AS (       /* CoinJoin definition satisfied */
    SELECT *
    FROM tx
    WHERE output_cnt > 2
      AND output_val <= input_val
      AND has_dup_out = 1
),

network_month AS (     /* totals for whole network */
    SELECT
        month,
        COUNT(*)                              AS total_tx,
        SUM(output_cnt + input_cnt)           AS total_utxos,
        SUM(input_val)                        AS total_volume
    FROM tx
    GROUP BY month
),

coinjoin_month AS (    /* totals for CoinJoin subset */
    SELECT
        month,
        COUNT(*)                              AS cj_tx,
        SUM(output_cnt + input_cnt)           AS cj_utxos,
        SUM(input_val)                        AS cj_volume
    FROM coinjoin_tx
    GROUP BY month
)

SELECT
    n.month                                                AS "MONTH",
    ROUND(COALESCE(c.cj_tx    , 0) / NULLIF(n.total_tx   , 0) * 100, 4) AS "COINJOIN_TX_PERCENT",
    ROUND(COALESCE(c.cj_utxos , 0) / NULLIF(n.total_utxos, 0) * 100, 4) AS "COINJOIN_UTXO_PERCENT",
    ROUND(COALESCE(c.cj_volume, 0) / NULLIF(n.total_volume,0) * 100, 4) AS "COINJOIN_VOLUME_PERCENT"
FROM network_month n
LEFT JOIN coinjoin_month c
  ON n.month = c.month
ORDER BY n.month;
WITH tx_2021 AS (        -- 1.  All 2021 Bitcoin transactions
    SELECT
        "hash"                       AS tx_hash,
        "block_timestamp_month",
        "input_count",
        "output_count",
        "input_value",
        "output_value"
    FROM CRYPTO.CRYPTO_BITCOIN.TRANSACTIONS
    WHERE TO_CHAR("block_timestamp_month", 'YYYY') = '2021'
), 
outs_aggr AS (           -- 2.  How many outputs & how many distinct values per tx
    SELECT
        "transaction_hash"           AS tx_hash,
        COUNT(*)                     AS num_outputs,
        COUNT(DISTINCT "value")      AS distinct_value_cnt
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS
    GROUP BY
        "transaction_hash"
), 
flagged AS (              -- 3.  Mark CoinJoin transactions
    SELECT
        t."block_timestamp_month",
        t."input_count",
        t."output_count",
        t."input_value",
        t."output_value",
        CASE
            WHEN t."output_count" > 2                      -- more than 2 outputs
             AND t."output_value" <= t."input_value"       -- pays out ≤ inputs
             AND oa.num_outputs     > oa.distinct_value_cnt-- ≥2 equal-value outs
            THEN 1 ELSE 0
        END                                                AS is_coinjoin
    FROM tx_2021 t
    LEFT JOIN outs_aggr oa
        ON t.tx_hash = oa.tx_hash
), 
month_stats AS (          -- 4.  Monthly aggregates
    SELECT
        MONTH("block_timestamp_month")                                   AS month_num,
        COUNT(*)                                                         AS total_tx,
        SUM(is_coinjoin)                                                 AS cj_tx,
        SUM("input_count")                                               AS total_inputs,
        SUM("output_count")                                              AS total_outputs,
        SUM(CASE WHEN is_coinjoin=1 THEN "input_count"  ELSE 0 END)      AS cj_inputs,
        SUM(CASE WHEN is_coinjoin=1 THEN "output_count" ELSE 0 END)      AS cj_outputs,
        SUM("output_value")                                              AS total_vol,
        SUM(CASE WHEN is_coinjoin=1 THEN "output_value" ELSE 0 END)      AS cj_vol
    FROM flagged
    GROUP BY
        MONTH("block_timestamp_month")
), 
percents AS (             -- 5.  Compute required percentages
    SELECT
        month_num,
        ROUND(cj_tx        * 100.0 / NULLIF(total_tx,      0),1) AS pct_coinjoin_tx,
        ROUND(((cj_inputs  * 100.0 / NULLIF(total_inputs,  0)) +
               (cj_outputs * 100.0 / NULLIF(total_outputs,0)))/2,1) AS pct_utxos,
        ROUND(cj_vol       * 100.0 / NULLIF(total_vol,     0),1) AS pct_volume
    FROM month_stats
)
-- 6.  Return the month with the highest CoinJoin volume share
SELECT
    month_num                                    AS month_2021,
    pct_coinjoin_tx                              AS pct_coinjoin_transactions,
    pct_utxos                                    AS pct_utxos_in_coinjoin,
    pct_volume                                   AS pct_volume_in_coinjoin
FROM percents
QUALIFY pct_volume = MAX(pct_volume) OVER ()
ORDER BY month_2021;
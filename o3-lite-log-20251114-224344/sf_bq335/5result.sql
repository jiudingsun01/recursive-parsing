WITH  /* --- 1) Inputs in Oct-2017 ---------------------------------------- */
btc_in_oct17 AS (
    SELECT
        i."block_timestamp"                                   AS block_ts ,
        f.value::STRING                                       AS address ,
        i."value"::NUMBER                                     AS tx_value
    FROM CRYPTO.CRYPTO_BITCOIN.INPUTS i ,
         LATERAL FLATTEN( INPUT => i."addresses" ) f
    WHERE i."block_timestamp" >= 1506816000000000         -- 2017-10-01 00:00:00 UTC
      AND i."block_timestamp" <  1509494400000000         -- 2017-11-01 00:00:00 UTC
),
/* --- 2) Outputs in Oct-2017 --------------------------------------------- */
btc_out_oct17 AS (
    SELECT
        o."block_timestamp"                                   AS block_ts ,
        f.value::STRING                                       AS address ,
        o."value"::NUMBER                                     AS tx_value
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS o ,
         LATERAL FLATTEN( INPUT => o."addresses" ) f
    WHERE o."block_timestamp" >= 1506816000000000
      AND o."block_timestamp" <  1509494400000000
),
/* --- 3) Union of all address involvements ------------------------------- */
btc_io_oct17 AS (
    SELECT * FROM btc_in_oct17
    UNION ALL
    SELECT * FROM btc_out_oct17
),
/* --- 4) Per-address statistics ----------------------------------------- */
addr_stats AS (
    SELECT
        address ,
        MAX(block_ts)                          AS last_ts ,          -- last tx (µs)
        SUM(tx_value)                          AS total_value        -- total value in Oct-17
    FROM btc_io_oct17
    GROUP BY address
),
/* --- 5) Latest final-transaction timestamp across all addresses --------- */
max_ts AS (
    SELECT MAX(last_ts) AS max_last_ts
    FROM addr_stats
),
/* --- 6) Addresses whose final tx occurred on that latest date ----------- */
candidates AS (
    SELECT a.*
    FROM   addr_stats a
    JOIN   max_ts     m  ON a.last_ts = m.max_last_ts
)
/* --- 7) Pick address with highest Oct-17 volume (ties resolved here) ---- */
SELECT
    address                                               AS "ADDRESS" ,
    TO_DATE( TO_TIMESTAMP( last_ts / 1e6 ) )              AS "LAST_TX_DATE" ,
    ROUND( total_value , 4 )                              AS "TOTAL_VALUE_OCT2017"
FROM   candidates
ORDER BY total_value DESC
LIMIT 1;
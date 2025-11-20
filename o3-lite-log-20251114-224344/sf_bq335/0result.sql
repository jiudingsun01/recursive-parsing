WITH all_oct17_btc_txs AS (   -- combine INPUTS and OUTPUTS for Oct-2017
    SELECT
        f.value::string                       AS "ADDRESS",
        i."block_timestamp"                   AS "TS",
        i."value"::NUMBER                     AS "VALUE"
    FROM CRYPTO.CRYPTO_BITCOIN.INPUTS i,
         LATERAL FLATTEN(input => i."addresses") f
    WHERE i."block_timestamp" >= 1506816000000000   -- 2017-10-01 00:00:00 UTC
      AND i."block_timestamp" <  1509494400000000   -- 2017-11-01 00:00:00 UTC

    UNION ALL

    SELECT
        f.value::string                       AS "ADDRESS",
        o."block_timestamp"                   AS "TS",
        o."value"::NUMBER                     AS "VALUE"
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS o,
         LATERAL FLATTEN(input => o."addresses") f
    WHERE o."block_timestamp" >= 1506816000000000
      AND o."block_timestamp" <  1509494400000000
),
per_address AS (        -- last tx timestamp and total value per address
    SELECT
        "ADDRESS",
        MAX("TS")            AS "LATEST_TS",
        SUM("VALUE")         AS "TOTAL_VALUE"
    FROM all_oct17_btc_txs
    GROUP BY "ADDRESS"
),
max_ts AS (              -- latest timestamp reached by any address
    SELECT MAX("LATEST_TS") AS "MAX_TS"
    FROM per_address
)
SELECT
    p."ADDRESS",
    p."LATEST_TS"     AS "FINAL_TX_TIMESTAMP",
    p."TOTAL_VALUE"   AS "OCT17_TOTAL_VALUE"
FROM per_address p
JOIN max_ts m
  ON p."LATEST_TS" = m."MAX_TS"
ORDER BY p."TOTAL_VALUE" DESC
LIMIT 1;
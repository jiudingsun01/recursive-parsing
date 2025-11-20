WITH btc_oct_tx AS (   -- 1. collect every Bitcoin input & output that happened in Oct-2017
    SELECT
        TRIM(f.value::STRING)                                      AS "ADDRESS",
        t."block_timestamp"                                        AS "BLOCK_TS",
        t."value"::NUMBER                                          AS "TX_VALUE",
        CAST(TO_TIMESTAMP_NTZ(t."block_timestamp"/1000000) AS DATE) AS "TX_DATE"
    FROM "CRYPTO"."CRYPTO_BITCOIN"."INPUTS"  t,
         LATERAL FLATTEN(input => t."addresses") f
    WHERE CAST(TO_TIMESTAMP_NTZ(t."block_timestamp"/1000000) AS DATE)
          BETWEEN '2017-10-01' AND '2017-10-31'

    UNION ALL

    SELECT
        TRIM(f.value::STRING)                                      AS "ADDRESS",
        t."block_timestamp"                                        AS "BLOCK_TS",
        t."value"::NUMBER                                          AS "TX_VALUE",
        CAST(TO_TIMESTAMP_NTZ(t."block_timestamp"/1000000) AS DATE) AS "TX_DATE"
    FROM "CRYPTO"."CRYPTO_BITCOIN"."OUTPUTS" t,
         LATERAL FLATTEN(input => t."addresses") f
    WHERE CAST(TO_TIMESTAMP_NTZ(t."block_timestamp"/1000000) AS DATE)
          BETWEEN '2017-10-01' AND '2017-10-31'
),

addr_stats AS (        -- 2. last-transaction date and total value for each address in Oct-2017
    SELECT
        "ADDRESS",
        MAX("TX_DATE")                AS "LAST_DATE",
        SUM("TX_VALUE")               AS "TOTAL_VALUE"
    FROM btc_oct_tx
    GROUP BY "ADDRESS"
),

latest_day AS (        -- 3. the latest day any address transacted in Oct-2017
    SELECT MAX("LAST_DATE") AS "MAX_DATE"
    FROM addr_stats
),

tied_addrs AS (        -- 4. addresses whose final tx happened on that latest day
    SELECT a.*
    FROM   addr_stats  a
    JOIN   latest_day  d   ON a."LAST_DATE" = d."MAX_DATE"
)

-- 5. among tied addresses pick the one with highest total value
SELECT  "ADDRESS",
        "LAST_DATE",
        "TOTAL_VALUE"
FROM    tied_addrs
QUALIFY ROW_NUMBER() OVER (ORDER BY "TOTAL_VALUE" DESC) = 1;
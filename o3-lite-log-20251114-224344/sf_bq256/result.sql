/* 1) Address with the most successful transactions before 2021-09-01 (UTC)     */
/* 2) Sum every Wei credit, debit & gas fee for that address                    */
/* 3) Convert the resulting Wei balance to Ether (1 ETH = 10^18 Wei)            */

WITH most_active_addr AS (
    SELECT
        "from_address"  AS "addr",
        COUNT(*)        AS "tx_cnt"
    FROM CRYPTO.CRYPTO_ETHEREUM."TRANSACTIONS"
    WHERE "receipt_status" = 1                 -- successful transactions only
      AND "block_timestamp" < 1630454400000000 -- 2021-09-01 00:00:00 UTC (µs)
    GROUP BY "from_address"
    ORDER BY "tx_cnt" DESC
    LIMIT 1
),

incoming AS (   -- all successful incoming value transfers (incl. rewards)
    SELECT
        SUM("value") AS "incoming_wei"
    FROM CRYPTO.CRYPTO_ETHEREUM."TRACES" t
    JOIN most_active_addr a
      ON a."addr" = t."to_address"
    WHERE t."status" = 1
      AND (t."call_type" IS NULL
           OR LOWER(t."call_type") NOT IN ('delegatecall','callcode','staticcall'))
),

outgoing AS (   -- all successful outgoing value transfers
    SELECT
        SUM("value") AS "outgoing_wei"
    FROM CRYPTO.CRYPTO_ETHEREUM."TRACES" t
    JOIN most_active_addr a
      ON a."addr" = t."from_address"
    WHERE t."status" = 1
      AND (t."call_type" IS NULL
           OR LOWER(t."call_type") NOT IN ('delegatecall','callcode','staticcall'))
),

gas_fees AS (   -- gas spent (gas_limit * effective_price) for every tx sent
    SELECT
        SUM("gas" * COALESCE("receipt_effective_gas_price", "gas_price"))
            AS "gas_wei"
    FROM CRYPTO.CRYPTO_ETHEREUM."TRANSACTIONS" tx
    JOIN most_active_addr a
      ON a."addr" = tx."from_address"
)

SELECT
    a."addr"                                                AS "ethereum_address",
    ROUND(  ( COALESCE(i."incoming_wei",0)
            - COALESCE(o."outgoing_wei",0)
            - COALESCE(g."gas_wei",0) ) / 1e18 , 4)         AS "final_balance_ether"
FROM most_active_addr a
LEFT JOIN incoming  i ON 1=1
LEFT JOIN outgoing  o ON 1=1
LEFT JOIN gas_fees  g ON 1=1;
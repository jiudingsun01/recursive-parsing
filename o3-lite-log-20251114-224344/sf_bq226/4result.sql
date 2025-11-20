WITH "FILTERED_BLOCKS" AS (
    SELECT "block_hash"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US.BLOCKS
    WHERE "size" > 4096
      AND "block_timestamp" >= '2023-01-01'
),
"FILTERED_TX" AS (
    SELECT "from_address"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US.TRANSACTIONS  AS t
    JOIN "FILTERED_BLOCKS"                                               AS b
      ON t."block_hash" = b."block_hash"
    WHERE t."to_address" IS NOT NULL
)
SELECT CONCAT('https://cronoscan.com/address/', LOWER("from_address")) AS "SENDER_URL",
       COUNT(*)                                                        AS "TX_COUNT"
FROM "FILTERED_TX"
GROUP BY "SENDER_URL"
ORDER BY "TX_COUNT" DESC
LIMIT 1;
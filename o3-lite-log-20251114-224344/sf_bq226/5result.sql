WITH FILTERED_BLOCKS AS (
    SELECT "block_hash"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US."BLOCKS"
    WHERE "block_timestamp" >= '2023-01-01'
      AND "size" > 4096
), FILTERED_TRANSACTIONS AS (
    SELECT t."from_address"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US."TRANSACTIONS" t
    JOIN FILTERED_BLOCKS b
      ON t."block_hash" = b."block_hash"
    WHERE t."to_address" IS NOT NULL
)
SELECT CONCAT('https://cronoscan.com/address/', LOWER("from_address")) AS "sender_url"
FROM FILTERED_TRANSACTIONS
GROUP BY "from_address"
ORDER BY COUNT(*) DESC
LIMIT 1;
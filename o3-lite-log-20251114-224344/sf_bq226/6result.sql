WITH filtered_blocks AS (
    SELECT "block_hash"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US."BLOCKS"
    WHERE "block_timestamp" >= '2023-01-01'
      AND "size" > 4096
),
filtered_transactions AS (
    SELECT t."from_address"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US."TRANSACTIONS" t
    JOIN filtered_blocks b
      ON t."block_hash" = b."block_hash"
    WHERE t."to_address" IS NOT NULL
)
SELECT
    CONCAT('https://cronoscan.com/address/', LOWER("from_address")) AS "sender_url"
FROM filtered_transactions
GROUP BY "from_address"
ORDER BY COUNT(*) DESC
LIMIT 1;
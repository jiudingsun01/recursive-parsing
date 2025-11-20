WITH filtered_blocks AS (
    SELECT "block_hash"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US."BLOCKS"
    WHERE "size" > 4096
      AND "block_timestamp" >= '2023-01-01'
),
filtered_tx AS (
    SELECT t."from_address"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US."TRANSACTIONS" t
    JOIN filtered_blocks b
      ON t."block_hash" = b."block_hash"
    WHERE t."to_address" IS NOT NULL
)
SELECT
    'https://cronoscan.com/address/' || LOWER(ft."from_address") AS "sender_url"
FROM (
    SELECT
        "from_address",
        COUNT(*) AS tx_count
    FROM filtered_tx
    GROUP BY "from_address"
    ORDER BY tx_count DESC
    LIMIT 1
) ft;
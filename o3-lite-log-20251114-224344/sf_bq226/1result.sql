WITH blocks_filtered AS (
    SELECT "block_hash"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US.BLOCKS
    WHERE "size" > 4096
      AND "block_timestamp" >= '2023-01-01'
),
txs_filtered AS (
    SELECT t."from_address"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US.TRANSACTIONS t
    JOIN blocks_filtered b
      ON t."block_hash" = b."block_hash"
    WHERE t."to_address" IS NOT NULL
),
ranked_senders AS (
    SELECT
        "from_address",
        COUNT(*) AS tx_count,
        ROW_NUMBER() OVER (ORDER BY COUNT(*) DESC) AS rn
    FROM txs_filtered
    GROUP BY "from_address"
)
SELECT
    'https://cronoscan.com/address/' || LOWER("from_address") AS sender_address_url
FROM ranked_senders
WHERE rn = 1;
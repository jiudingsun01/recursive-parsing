SELECT 
  CONCAT('https://cronoscan.com/address/', LOWER("from_address")) AS "most_frequent_sender_url"
FROM (
  SELECT 
    t."from_address",
    COUNT(*) AS "tx_count"
  FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US.TRANSACTIONS t
  JOIN GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US.BLOCKS b
    ON t."block_hash" = b."block_hash"
  WHERE 
        b."block_timestamp" >= '2023-01-01'         -- since Jan 1, 2023
    AND b."size" > 4096                             -- blocks larger than 4096 bytes
    AND t."to_address" IS NOT NULL                  -- only transactions with a non-null recipient
    AND t."to_address" <> ''                        -- recipient address not empty
  GROUP BY 
    t."from_address"
  ORDER BY 
    "tx_count" DESC
  LIMIT 1                                           -- most frequently used sender
);
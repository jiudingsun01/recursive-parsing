SELECT 
       CONCAT('https://cronoscan.com/address/', "t"."from_address") AS "sender_url"
FROM   GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US.TRANSACTIONS AS "t"
JOIN   GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US.BLOCKS       AS "b"
       ON "t"."block_hash" = "b"."block_hash"
WHERE  "t"."to_address" IS NOT NULL
  AND  "b"."size" > 4096
  AND  "b"."block_timestamp" >= '2023-01-01 00:00:00'
GROUP BY "sender_url"
ORDER BY COUNT(*) DESC
LIMIT 1;
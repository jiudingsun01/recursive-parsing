WITH all_timestamps AS (

    /* Polygon – timestamps are TIMESTAMP_NTZ already */
    SELECT 
        "block_timestamp"          AS ts
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_POLYGON_MAINNET_US."TRANSACTIONS"

    UNION ALL

    /* Cronos – timestamps are TIMESTAMP_NTZ already */
    SELECT 
        "block_timestamp"          AS ts
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US."TRANSACTIONS"

    UNION ALL

    /* Tron LOGS – timestamps are TIMESTAMP_NTZ */
    SELECT 
        "block_timestamp"          AS ts
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_TRON_MAINNET_US."LOGS"

    UNION ALL

    /* Arbitrum LOGS – timestamps stored as micro-seconds (NUMBER) */
    SELECT 
        TO_TIMESTAMP_LTZ("block_timestamp" / 1e6)  AS ts
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_ARBITRUM_ONE_US."LOGS"

    UNION ALL

    /* Arbitrum DECODED_EVENTS – timestamps stored as micro-seconds (NUMBER) */
    SELECT 
        TO_TIMESTAMP_LTZ("BLOCK_TIMESTAMP" / 1e6)  AS ts
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_ARBITRUM_ONE_US."DECODED_EVENTS"
)

SELECT
    YEAR(ts)                                      AS "YEAR",
    MONTH(ts)                                     AS "MONTH",
    COUNT(*)                                      AS "MONTHLY_TRANSACTION_COUNT",
    ROUND(
        COUNT(*) 
        / CASE 
            WHEN MONTH(ts) IN (1, 3, 5, 7, 8, 10, 12)                                      THEN 31*24*60*60      -- 31-day months
            WHEN MONTH(ts) IN (4, 6, 9, 11)                                              THEN 30*24*60*60      -- 30-day months
            WHEN MONTH(ts) = 2 AND (MOD(YEAR(ts),400)=0 OR (MOD(YEAR(ts),4)=0 AND MOD(YEAR(ts),100)<>0))
                                                                                         THEN 29*24*60*60      -- February in a leap year
            ELSE                                                                          28*24*60*60          -- February in a common year
          END
        , 4)                                      AS "TRANSACTIONS_PER_SECOND"
FROM all_timestamps
WHERE YEAR(ts) = 2023
GROUP BY 
    YEAR(ts),
    MONTH(ts)
ORDER BY 
    "MONTHLY_TRANSACTION_COUNT" DESC;
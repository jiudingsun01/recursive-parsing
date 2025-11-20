WITH all_tx AS (

    /* Polygon Mainnet – TRANSACTIONS (timestamp is TIMESTAMP_NTZ) */
    SELECT 
        EXTRACT(year  FROM "block_timestamp") AS "year",
        EXTRACT(month FROM "block_timestamp") AS "month"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_POLYGON_MAINNET_US."TRANSACTIONS"

    UNION ALL
    
    /* Cronos Mainnet – TRANSACTIONS (timestamp is TIMESTAMP_NTZ) */
    SELECT 
        EXTRACT(year  FROM "block_timestamp") AS "year",
        EXTRACT(month FROM "block_timestamp") AS "month"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US."TRANSACTIONS"

    UNION ALL
    
    /* Tron Mainnet – LOGS (timestamp is TIMESTAMP_NTZ) */
    SELECT 
        EXTRACT(year  FROM "block_timestamp") AS "year",
        EXTRACT(month FROM "block_timestamp") AS "month"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_TRON_MAINNET_US."LOGS"

    UNION ALL
    
    /* Arbitrum One – LOGS (timestamp stored as micro-seconds since epoch) */
    SELECT 
        EXTRACT(year  FROM TO_TIMESTAMP("block_timestamp" / 1000000))  AS "year",
        EXTRACT(month FROM TO_TIMESTAMP("block_timestamp" / 1000000))  AS "month"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_ARBITRUM_ONE_US."LOGS"
    
    UNION ALL
    
    /* Arbitrum One – DECODED_EVENTS (timestamp stored as micro-seconds since epoch) */
    SELECT 
        EXTRACT(year  FROM TO_TIMESTAMP("BLOCK_TIMESTAMP" / 1000000))  AS "year",
        EXTRACT(month FROM TO_TIMESTAMP("BLOCK_TIMESTAMP" / 1000000))  AS "month"
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_ARBITRUM_ONE_US."DECODED_EVENTS"
),

/* keep only year 2023 */
filtered AS (
    SELECT "year", "month"
    FROM all_tx
    WHERE "year" = 2023
),

/* aggregate monthly counts */
monthly_counts AS (
    SELECT 
        "year",
        "month",
        COUNT(*) AS "monthly_transaction_count"
    FROM filtered
    GROUP BY "year", "month"
)

/* final output with transactions-per-second */
SELECT
    "year",
    "month",
    "monthly_transaction_count",
    ROUND(
        "monthly_transaction_count" 
        / NULLIF(
              DATEDIFF(
                  'second',
                  DATE_FROM_PARTS("year", "month", 1),
                  DATEADD(month, 1, DATE_FROM_PARTS("year", "month", 1))
              ),
              0
          ),
        4
    ) AS "transactions_per_second"
FROM monthly_counts
ORDER BY "monthly_transaction_count" DESC;
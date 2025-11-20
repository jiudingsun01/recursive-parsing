WITH all_tx AS (   -- collect every transaction timestamp from all available *TRANSACTIONS tables
    SELECT "block_timestamp"::TIMESTAMP_NTZ AS ts
    FROM "GOOG_BLOCKCHAIN"."GOOG_BLOCKCHAIN_POLYGON_MAINNET_US"."TRANSACTIONS"
    
    UNION ALL
    
    SELECT "block_timestamp"::TIMESTAMP_NTZ AS ts
    FROM "GOOG_BLOCKCHAIN"."GOOG_BLOCKCHAIN_CRONOS_MAINNET_US"."TRANSACTIONS"
),

monthly_totals AS (   -- aggregate per month (year-month) for 2023
    SELECT
        EXTRACT(year  FROM ts)          AS "YEAR",
        EXTRACT(month FROM ts)          AS "MONTH",
        COUNT(*)                        AS tx_count
    FROM all_tx
    WHERE EXTRACT(year FROM ts) = 2023          -- keep only year 2023
    GROUP BY
        EXTRACT(year  FROM ts),
        EXTRACT(month FROM ts)
)

SELECT
    "YEAR",
    "MONTH",
    tx_count                                                  AS monthly_transaction_count,
    
    /* seconds in the month = difference between first day of month and first day of next month */
    ROUND(
        tx_count
        / NULLIF(
              DATEDIFF(
                  'second',
                  TO_TIMESTAMP_NTZ(DATE_FROM_PARTS("YEAR","MONTH",1)),
                  TO_TIMESTAMP_NTZ(DATEADD(month,1,DATE_FROM_PARTS("YEAR","MONTH",1)))
              )
          , 0)
    , 4)                                                      AS transactions_per_second
FROM monthly_totals
ORDER BY
    monthly_transaction_count DESC;
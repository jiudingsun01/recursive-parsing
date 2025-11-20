WITH monthly_ts AS (
    /* collect all transaction timestamps for the year 2023 */
    SELECT DATE_TRUNC('month', "block_timestamp") AS month_start
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_POLYGON_MAINNET_US."TRANSACTIONS"
    WHERE YEAR("block_timestamp") = 2023

    UNION ALL

    SELECT DATE_TRUNC('month', "block_timestamp") AS month_start
    FROM GOOG_BLOCKCHAIN.GOOG_BLOCKCHAIN_CRONOS_MAINNET_US."TRANSACTIONS"
    WHERE YEAR("block_timestamp") = 2023
),
month_agg AS (
    /* aggregate counts and compute seconds in each month */
    SELECT
        EXTRACT(year  FROM month_start)                                            AS "year",
        EXTRACT(month FROM month_start)                                            AS "month",
        COUNT(*)                                                                   AS monthly_transaction_count,
        DATEDIFF(
            second,
            month_start,
            DATEADD(month, 1, month_start)
        )                                                                          AS seconds_in_month
    FROM monthly_ts
    GROUP BY month_start
)
SELECT
    "year",
    "month",
    monthly_transaction_count,
    ROUND(monthly_transaction_count / seconds_in_month, 4) AS transactions_per_second
FROM month_agg
ORDER BY monthly_transaction_count DESC;
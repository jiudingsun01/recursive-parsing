WITH tx_daily AS (
    SELECT 
        CAST(DATE_TRUNC('day', TO_TIMESTAMP("block_timestamp" / 1000000)) AS DATE) AS "tx_date",
        "amount"::NUMBER AS "amount"
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSACTIONS
),
agg AS (
    SELECT 
        "tx_date",
        SUM("amount") AS "total_amount"
    FROM tx_daily
    WHERE "tx_date" < '2022-01-01'
    GROUP BY "tx_date"
)
SELECT 
    "tx_date",
    "total_amount"
FROM agg
ORDER BY "total_amount" DESC
LIMIT 1;
SELECT 
    CAST(DATE_TRUNC('day', TO_TIMESTAMP_LTZ("block_timestamp", 6)) AS DATE) AS "date",
    SUM("amount") AS "total_transaction_amount"
FROM CRYPTO.CRYPTO_ZILLIQA."TRANSACTIONS"
WHERE TO_TIMESTAMP_LTZ("block_timestamp", 6) < '2022-01-01'
GROUP BY "date"
ORDER BY "total_transaction_amount" DESC
LIMIT 1;
WITH daily_totals AS (
    SELECT
        TO_DATE(TO_TIMESTAMP("block_timestamp" / 1000000))        AS "tx_date",
        CAST("amount" AS NUMBER)                                  AS "amount_num"
    FROM CRYPTO.CRYPTO_ZILLIQA.TRANSACTIONS
)
SELECT
    "tx_date"                                                    AS "date",
    SUM("amount_num")                                            AS "total_amount"
FROM daily_totals
WHERE "tx_date" < '2022-01-01'
GROUP BY "tx_date"
ORDER BY "total_amount" DESC
LIMIT 1;
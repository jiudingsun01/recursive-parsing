WITH date_series AS (
    -- build one row for every calendar day from 2018-08-30 to 2018-09-30 (32 days)
    SELECT DATEADD(day, seq4(), '2018-08-30'::DATE) AS "date"
    FROM TABLE(GENERATOR(ROWCOUNT => 32))
),
daily_new AS (
    -- count new contract creations per day, split by creator type
    SELECT
        TO_DATE(TO_TIMESTAMP("block_timestamp" / 1000000))                                       AS "date",
        SUM(CASE WHEN "trace_address" IS NULL THEN 1 ELSE 0 END)                                AS new_external,
        SUM(CASE WHEN "trace_address" IS NOT NULL THEN 1 ELSE 0 END)                            AS new_contract
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "trace_type" = 'create'
      AND TO_DATE(TO_TIMESTAMP("block_timestamp" / 1000000))
            BETWEEN '2018-08-30' AND '2018-09-30'
    GROUP BY 1
)
SELECT
    ds."date",
    -- cumulative total of contracts created by external users
    SUM(COALESCE(dn.new_external , 0)) 
        OVER (ORDER BY ds."date" ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) 
        AS cumulative_external_creations,
    -- cumulative total of contracts created by other contracts
    SUM(COALESCE(dn.new_contract , 0)) 
        OVER (ORDER BY ds."date" ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) 
        AS cumulative_contract_creations
FROM date_series ds
LEFT JOIN daily_new dn
       ON ds."date" = dn."date"
ORDER BY ds."date";
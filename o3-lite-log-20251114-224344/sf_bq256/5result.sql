WITH successful_tx_before_cutoff AS (
    SELECT 
        "from_address"                         AS address ,
        COUNT(*)                               AS tx_cnt
    FROM CRYPTO.CRYPTO_ETHEREUM."TRANSACTIONS"
    WHERE 
        "block_timestamp" < 1630454400000000        -- 2021-09-01 00:00:00 UTC (µs)
        AND "receipt_status" = 1
        AND "from_address" IS NOT NULL
    GROUP BY "from_address"
), top_sender AS (
    SELECT address
    FROM successful_tx_before_cutoff
    ORDER BY tx_cnt DESC
    LIMIT 1
), incoming_wei AS (
    SELECT 
        COALESCE(SUM(TO_NUMBER("value")),0) AS in_wei
    FROM CRYPTO.CRYPTO_ETHEREUM."TRACES"  t
    JOIN top_sender                        s
      ON t."to_address" = s.address
    WHERE 
        (t."call_type" IS NULL 
         OR UPPER(t."call_type") NOT IN ('DELEGATECALL','CALLCODE','STATICCALL'))
        AND t."status" = 1
), outgoing_wei AS (
    SELECT 
        COALESCE(SUM(TO_NUMBER("value")),0) AS out_wei
    FROM CRYPTO.CRYPTO_ETHEREUM."TRACES"  t
    JOIN top_sender                        s
      ON t."from_address" = s.address
    WHERE 
        (t."call_type" IS NULL 
         OR UPPER(t."call_type") NOT IN ('DELEGATECALL','CALLCODE','STATICCALL'))
        AND t."status" = 1
), gas_fees_wei AS (
    SELECT 
        COALESCE(SUM( COALESCE("receipt_effective_gas_price","gas_price") * "gas"),0) AS gas_wei
    FROM CRYPTO.CRYPTO_ETHEREUM."TRANSACTIONS" tx
    JOIN top_sender                            s
      ON tx."from_address" = s.address
), balance_wei AS (
    SELECT 
        (in_wei - out_wei - gas_wei) AS final_wei
    FROM incoming_wei , outgoing_wei , gas_fees_wei
)
SELECT 
    s.address                                            AS "address",
    ROUND( final_wei / POW(10,18) , 4)                   AS "final_balance_in_ether"
FROM top_sender s
JOIN balance_wei b
  ON 1=1;
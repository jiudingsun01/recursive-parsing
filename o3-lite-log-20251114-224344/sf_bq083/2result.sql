WITH usdc_tx AS (   -- 2023 transactions that call USDC mint or burn
    SELECT
        "block_timestamp",
        "input"
    FROM CRYPTO.CRYPTO_ETHEREUM."TRANSACTIONS"
    WHERE LOWER("to_address") = '0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48'
      AND ( "input" ILIKE '0x40c10f19%' OR "input" ILIKE '0x42966c68%' )
      AND "block_timestamp" BETWEEN 1672531200000000     -- 2023-01-01 00:00:00 UTC (µs)
                                AND 1704067199000000     -- 2023-12-31 23:59:59 UTC (µs)
),
parsed AS (         -- extract amount, convert hex→decimal, apply + / – sign
    SELECT
        TO_DATE( TO_TIMESTAMP( "block_timestamp" / 1e6 ) )                                   AS "date",
        CASE WHEN SUBSTR(LOWER("input"), 1, 10) = '0x40c10f19' THEN  1 ELSE -1 END           -- mint=+1, burn=-1
        *
        (
            COALESCE(
                TRY_TO_NUMBER(                                                               -- 32-byte hex → decimal
                    UPPER(
                        SUBSTR(
                            "input",
                            CASE
                                WHEN SUBSTR(LOWER("input"),1,10) = '0x40c10f19'
                                THEN 75        -- start of 2nd parameter (mint amount)
                                ELSE 11        -- start of 1st parameter (burn amount)
                            END,
                            64                 -- 32-byte/64-hex-char amount
                        )
                    ),
                    'XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX'       -- 64-hex format
                ),
                0
            ) / 1e6                                                                          -- adjust for 6 decimals
        ) AS delta_usd
    FROM usdc_tx
)

SELECT
    "date",
    TO_CHAR( ROUND( SUM(delta_usd), 4 ),
             'FM$999,999,999,999,999,990.0000' )  AS "Δ Total Market Value"
FROM parsed
GROUP BY "date"
ORDER BY "date" DESC;
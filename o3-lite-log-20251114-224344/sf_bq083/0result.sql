WITH usdc_ops AS (
    /* 1. isolate every 2023 mint / burn call to the USDC contract          */
    SELECT
        DATE_TRUNC(
            'DAY',
            TO_TIMESTAMP_NTZ("block_timestamp" / 1000000)
        )                                                         AS "date",
        
        /* +1 = mint , -1 = burn                                          */
        CASE
            WHEN "input" ILIKE '0x40c10f19%' THEN  1
            ELSE                                    -1
        END                                                       AS "sign",
        
        /* hex‐encoded amount (32-byte word)                            */
        CASE
            WHEN "input" ILIKE '0x40c10f19%'               -- mint: amount is the 2nd param
                 THEN UPPER(SUBSTR("input", 75, 64))
            ELSE                                           -- burn: amount is the 1st param
                 UPPER(SUBSTR("input", 11, 64))
        END                                                       AS "amount_hex"
    FROM CRYPTO.CRYPTO_ETHEREUM."TRANSACTIONS"
    WHERE
          "to_address" ILIKE '0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48'   -- USDC contract
      AND ("input" ILIKE '0x40c10f19%' OR "input" ILIKE '0x42966c68%')      -- mint / burn
      AND DATE_TRUNC( 'YEAR', TO_TIMESTAMP_NTZ("block_timestamp" / 1000000) ) 
            = '2023-01-01'                                                  -- only year 2023
), parsed AS (
    /* 2. convert the 32-byte hex to a numeric value, scale from 1e6       */
    SELECT
        "date",
        "sign",
        COALESCE(
            TRY_TO_NUMBER( NULLIF(LTRIM("amount_hex", '0'), ''), 16 ),
            0
        ) / 1e6                                                 AS "amount_usdc"
    FROM usdc_ops
)

SELECT
    "date",
    TO_CHAR(
        SUM("sign" * "amount_usdc"),
        'FM$999,999,999,999,999,990.0000'
    ) AS "Δ Total Market Value"
FROM parsed
GROUP BY "date"
ORDER BY "date" DESC;
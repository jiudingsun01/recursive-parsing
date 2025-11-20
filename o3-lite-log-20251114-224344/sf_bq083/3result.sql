/*  Daily net change (mint – burn) of USDC in 2023, expressed in USD  */
WITH raw_tx AS (   
    SELECT
        DATE_TRUNC(
            'day',
            TO_TIMESTAMP_NTZ("block_timestamp" / 1000000)
        )                                            AS "day",
        
        /* +1 for mint, -1 for burn */
        CASE
            WHEN LOWER("input") LIKE '0x40c10f19%'              THEN  1      /* mint */
            ELSE                                                    -1      /* burn */
        END                                              AS "sign",
        
        /* pick the 32-byte amount depending on function */
        CASE
            WHEN LOWER("input") LIKE '0x40c10f19%'              /* mint(address,uint256) */
                 THEN SUBSTR("input", 75 , 64)
            ELSE                                                /* burn(uint256)         */
                 SUBSTR("input", 11 , 64)
        END                                              AS "hex_amount"
        
    FROM   CRYPTO.CRYPTO_ETHEREUM."TRANSACTIONS"
    WHERE  LOWER("to_address") = '0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48'
      AND ( LOWER("input") LIKE '0x40c10f19%'                /* mint  */
            OR LOWER("input") LIKE '0x42966c68%' )           /* burn  */
      AND  TO_TIMESTAMP_NTZ("block_timestamp" / 1000000)
              BETWEEN '2023-01-01' AND '2023-12-31 23:59:59'
),

amounts AS (
    SELECT
        "day",
        "sign" *
        (
            /* convert hex → decimal using a fixed 64-char HEX format mask */
            COALESCE(
                TRY_TO_NUMBER(
                    /* ensure non-empty, uppercase hex without leading zeros */
                    CASE
                        WHEN REGEXP_REPLACE("hex_amount", '^0+', '') = '' 
                             THEN '0'
                        ELSE UPPER(REGEXP_REPLACE("hex_amount", '^0+', ''))
                    END,
                    'XXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXXX'   -- 64 X's
                ),
                0
            ) / 1e6         /* USDC has 6 decimal places */
        )                                   AS "delta_usd"
    FROM raw_tx
)

SELECT
    "day",
    TO_CHAR( SUM("delta_usd"), 'FM$999,999,999,999,990.0000') AS "Δ Total Market Value"
FROM   amounts
GROUP  BY "day"
ORDER  BY "day" DESC;
WITH raw_tx AS (     /* 1. mint (+) & burn (-) calls to USDC during 2023 */
    SELECT
        TO_DATE( TO_TIMESTAMP_NTZ("block_timestamp" / 1000000) )                              AS "dt",
        CASE
            WHEN LOWER(SUBSTR("input",1,10)) = '0x40c10f19' THEN  1      -- mint
            ELSE                                                         -1      -- burn
        END                                                                      AS "sgn",
        /* pick the 32-byte amount argument                                   */
        CASE
            WHEN LOWER(SUBSTR("input",1,10)) = '0x40c10f19'
                 THEN SUBSTR("input", 75, 64)      /* mint: 2nd parameter  */
            ELSE  SUBSTR("input", 11, 64)          /* burn: only parameter */
        END                                                                              AS "amt_hex"
    FROM CRYPTO.CRYPTO_ETHEREUM.TRANSACTIONS
    WHERE LOWER("to_address") = '0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48'
      AND ( "input" LIKE '0x40c10f19%' OR "input" LIKE '0x42966c68%' )
      AND DATE_PART('year', TO_TIMESTAMP_NTZ("block_timestamp" / 1000000)) = 2023
), parsed AS (       /* 2. hex → decimal (USDC has 6 decimals; divide by 1,000,000) */
    SELECT
        "dt",
        "sgn",
        IFF(
            LENGTH(LTRIM("amt_hex",'0')) = 0,
            0,
            TO_NUMBER(
                UPPER(LTRIM("amt_hex",'0')),
                REPEAT('X', LENGTH(LTRIM("amt_hex",'0')))
            )
        ) / 1000000.0                                                               AS "delta_tokens"
    FROM raw_tx
), daily AS (       /* 3. apply sign and aggregate per day */
    SELECT
        "dt",
        SUM("sgn" * "delta_tokens") AS "delta_value"
    FROM parsed
    GROUP BY "dt"
)
SELECT
    "dt"                                                                AS "DATE",
    TO_CHAR(
        "delta_value",
        'FM$999,999,999,999,999,999,990.0000'
    )                                                                   AS "Δ Total Market Value"
FROM daily
ORDER BY "DATE" DESC;
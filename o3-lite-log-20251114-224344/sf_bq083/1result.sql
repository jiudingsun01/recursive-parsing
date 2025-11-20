/*  Daily net change (mint – burn) of USDC supply in 2023           */

WITH usdc_events AS (
    SELECT
        DATE_TRUNC(
            'day',
            TO_TIMESTAMP("block_timestamp" / 1000000)      -- µs → s
        )::DATE                                            AS event_date,

        /* +1 for mint (0x40c10f19), –1 for burn (0x42966c68) */
        CASE
            WHEN LEFT("input", 10) = '0x40c10f19' THEN  1
            ELSE                                         -1
        END                                                AS sign,

        /* 32-byte amount field (hex)                       */
        CASE
            WHEN LEFT("input", 10) = '0x40c10f19'          -- mint: skip selector (8 bytes) + address (32 bytes)
                 THEN SUBSTR("input", 75, 64)
            ELSE                                           -- burn: right after selector
                 SUBSTR("input", 11, 64)
        END                                                AS amount_hex
    FROM CRYPTO.CRYPTO_ETHEREUM.TRACES
    WHERE "to_address" = '0xa0b86991c6218b36c1d19d4a2e9eb0ce3606eb48'   -- USDC contract
      AND LEFT("input", 10) IN ('0x40c10f19', '0x42966c68')             -- mint or burn
      AND YEAR(TO_TIMESTAMP("block_timestamp" / 1000000)) = 2023        -- only year 2023
)

SELECT
    event_date                                           AS "DATE",
    TO_CHAR(                                             -- format as USD with 4 decimals
        SUM(
            sign *
            COALESCE(
                TRY_TO_NUMBER(
                    UPPER( NULLIF( LTRIM(amount_hex, '0'), '' ) ), 16  -- hex → number
                ),
                0
            )
        ) / 1000000,                                      -- from micro-USDC to USDC
        'FM$999,999,999,999,990.0000'
    )                                                     AS "Δ Total Market Value"
FROM usdc_events
GROUP BY event_date
ORDER BY event_date DESC;
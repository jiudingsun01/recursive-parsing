WITH relevant_transfers AS (      -- 1. all transfers of the two requested tokens, signed by direction
    SELECT 
        LOWER("to_address")   AS address,
        TRY_CAST("value" AS NUMBER(38,0))        AS delta,
        "block_timestamp"
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") IN ( '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',
                                      '0x1e15c05cbad367f044cbfbafda3d9a1510db5513')

    UNION ALL

    SELECT 
        LOWER("from_address") AS address,
        -TRY_CAST("value" AS NUMBER(38,0))       AS delta,     -- negative for the sender
        "block_timestamp"
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") IN ( '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',
                                      '0x1e15c05cbad367f044cbfbafda3d9a1510db5513')
),                                                          -- 2. running balance per address
balances AS (
    SELECT
        address,
        "block_timestamp",
        delta,
        SUM(delta) OVER (PARTITION BY address 
                         ORDER BY "block_timestamp" 
                         ROWS BETWEEN UNBOUNDED PRECEDING AND CURRENT ROW) AS balance
    FROM relevant_transfers
    WHERE address IS NOT NULL
),                                                          -- 3. keep only the latest entry per address
latest_change AS (
    SELECT
        address,
        balance                                    AS current_balance,
        balance - delta                            AS previous_balance,
        ABS(delta)                                 AS abs_difference,
        ROW_NUMBER() OVER (PARTITION BY address 
                           ORDER BY "block_timestamp" DESC)  AS rn
    FROM balances
)
SELECT 
    address,
    previous_balance,
    current_balance,
    abs_difference
FROM latest_change
WHERE rn = 1                                      -- latest transfer per address
  AND address <> '0x0000000000000000000000000000000000000000'
ORDER BY abs_difference DESC
LIMIT 6;
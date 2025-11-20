/* 1) Combine all transfers (incoming as +value, outgoing as -value) 
      for the two requested ERC-20 tokens                                                    */
WITH transfers AS (
    SELECT
        LOWER("token_address")              AS token_address,
        LOWER("to_address")                 AS address,
        TRY_TO_DECIMAL("value")             AS amount
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") IN (
        '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',   -- BAT
        '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'    -- 2nd token
    )

    UNION ALL

    SELECT
        LOWER("token_address")              AS token_address,
        LOWER("from_address")               AS address,
        -TRY_TO_DECIMAL("value")            AS amount
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") IN (
        '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',
        '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
    )
),

/* 2) Aggregate to current balances per (address, token)                                      */
balances AS (
    SELECT
        address,
        token_address,
        SUM(amount)                         AS balance
    FROM transfers
    GROUP BY address, token_address
),

/* 3) Pivot the two token balances into separate columns                                      */
pivoted AS (
    SELECT
        address,
        COALESCE(MAX(CASE WHEN token_address = '0x0d8775f648430679a709e98d2b0cb6250d2887ef0'
                          THEN balance END), 0)          AS balance_token1,
        COALESCE(MAX(CASE WHEN token_address = '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
                          THEN balance END), 0)          AS balance_token2
    FROM balances
    GROUP BY address
),

/* 4) Calculate absolute difference between the two token balances                            */
diffs AS (
    SELECT
        address,
        balance_token1,
        balance_token2,
        ABS(balance_token1 - balance_token2) AS abs_diff
    FROM pivoted
    WHERE address <> '0x0000000000000000000000000000000000000000'    -- exclude zero address
)

/* 5) Return the six addresses with the largest absolute differences                         */
SELECT
    address
FROM diffs
ORDER BY abs_diff DESC
LIMIT 6;
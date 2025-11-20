WITH transfers AS (
    /* Collect all increases (+) and decreases (-) in token balances
       for the two specified token contracts                                     */
    SELECT
        LOWER("to_address")   AS address,
        TRY_CAST("value" AS NUMBER(38,0))          AS delta          -- incoming
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") IN (
        '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',
        '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
    )

    UNION ALL

    SELECT
        LOWER("from_address") AS address,
        -TRY_CAST("value" AS NUMBER(38,0))         AS delta          -- outgoing
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") IN (
        '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',
        '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
    )
),

/* For each address compute the largest absolute single-transfer change            */
address_max_diff AS (
    SELECT
        address,
        MAX(ABS(delta)) AS max_abs_difference
    FROM transfers
    WHERE address <> '0x0000000000000000000000000000000000000000'
    GROUP BY address
)

/* Return the six addresses with the greatest absolute differences                */
SELECT
    address,
    max_abs_difference
FROM address_max_diff
ORDER BY max_abs_difference DESC
LIMIT 6;
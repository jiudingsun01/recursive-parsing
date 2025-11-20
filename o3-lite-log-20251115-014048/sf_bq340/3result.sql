WITH relevant_transfers AS (
    /* Take every transfer of the two requested tokens
       and turn it into signed balance-changes per address      */
    SELECT
        LOWER("from_address")   AS address,
        -TRY_TO_DECIMAL("value") AS delta
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") IN (
              '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',
              '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
          )
      AND "from_address" IS NOT NULL

    UNION ALL

    SELECT
        LOWER("to_address")     AS address,
        TRY_TO_DECIMAL("value") AS delta
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE LOWER("token_address") IN (
              '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',
              '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
          )
      AND "to_address" IS NOT NULL
),
address_deltas AS (
    /* Aggregate the signed changes to get the net balance difference */
    SELECT
        address,
        SUM(delta)                                AS net_change,
        ABS(SUM(delta))                           AS absolute_change
    FROM relevant_transfers
    WHERE address <> '0x0000000000000000000000000000000000000000'
    GROUP BY address
)
SELECT
    address,
    net_change      AS "NET_BALANCE_CHANGE",
    absolute_change AS "ABSOLUTE_CHANGE"
FROM address_deltas
ORDER BY absolute_change DESC
LIMIT 6;
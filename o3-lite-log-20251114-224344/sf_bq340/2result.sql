WITH "TOKEN_MOVES" AS (
    /* outgoing transfers: balance decreases                                 */
    SELECT  LOWER("from_address")        AS "address",
            -TRY_TO_NUMBER("value")      AS "delta"
    FROM    CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE   LOWER("token_address") IN (
               '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',
               '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
            )

    UNION ALL

    /* incoming transfers: balance increases                                 */
    SELECT  LOWER("to_address")          AS "address",
            TRY_TO_NUMBER("value")       AS "delta"
    FROM    CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS
    WHERE   LOWER("token_address") IN (
               '0x0d8775f648430679a709e98d2b0cb6250d2887ef0',
               '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
            )
)

SELECT      "address",
            SUM("delta")                       AS "net_change",
            ABS(SUM("delta"))                  AS "absolute_difference"
FROM        "TOKEN_MOVES"
WHERE       "address" <> '0x0000000000000000000000000000000000000000'
GROUP BY    "address"
ORDER BY    "absolute_difference" DESC
LIMIT 6;
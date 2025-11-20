WITH combined AS (
    /* Bitcoin INPUTS that happened in Oct-2017 */
    SELECT
        addr.value::STRING                                              AS address ,
        DATE_TRUNC('day', TO_TIMESTAMP("block_timestamp" / 1000000))    AS tx_date ,
        "value"                                                         AS tx_value
    FROM CRYPTO.CRYPTO_BITCOIN.INPUTS ,
         LATERAL FLATTEN( input => "addresses" ) addr
    WHERE "block_timestamp" >= 1506816000000000      -- 2017-10-01 00:00:00 UTC
      AND "block_timestamp" <  1509494400000000      -- 2017-11-01 00:00:00 UTC

    UNION ALL

    /* Bitcoin OUTPUTS that happened in Oct-2017 */
    SELECT
        addr.value::STRING                                              AS address ,
        DATE_TRUNC('day', TO_TIMESTAMP("block_timestamp" / 1000000))    AS tx_date ,
        "value"                                                         AS tx_value
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS ,
         LATERAL FLATTEN( input => "addresses" ) addr
    WHERE "block_timestamp" >= 1506816000000000      -- 2017-10-01 00:00:00 UTC
      AND "block_timestamp" <  1509494400000000      -- 2017-11-01 00:00:00 UTC
),
/* compute last-transaction date and total value per address */
address_stats AS (
    SELECT
        address ,
        MAX(tx_date)                          AS last_tx_date ,
        SUM(tx_value)                         AS total_tx_value
    FROM combined
    GROUP BY address
),
/* latest date any address transacted in Oct-2017 */
max_date AS (
    SELECT MAX(last_tx_date) AS latest_oct_date
    FROM address_stats
)
/* pick the address(es) whose final transaction was on that latest day,
   and among ties keep the one with the greatest total value           */
SELECT address
FROM address_stats
WHERE last_tx_date = ( SELECT latest_oct_date FROM max_date )
ORDER BY total_tx_value DESC
LIMIT 1;
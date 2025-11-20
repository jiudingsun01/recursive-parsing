-- 1) Collect every Bitcoin input & output that occurred in October 2017  
-- 2) For every address, find the last (max) transaction date in that month  
--    and its total transacted value (sum of input + output values)  
-- 3) Keep only the address(es) whose last-transaction date is the very latest  
--    seen in October 2017, then pick the one with the largest total value

WITH btc_oct_2017 AS (          -- step 1: all BTC txs in Oct-2017
    SELECT
        TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp"/1e6)) AS tx_date,
        CAST("value" AS NUMBER)                          AS tx_value,
        f.value::STRING                                  AS address
    FROM CRYPTO.CRYPTO_BITCOIN.INPUTS,
         LATERAL FLATTEN(input => "addresses") f
    WHERE TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp"/1e6))
          BETWEEN '2017-10-01' AND '2017-10-31'

    UNION ALL

    SELECT
        TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp"/1e6)) AS tx_date,
        CAST("value" AS NUMBER)                          AS tx_value,
        f.value::STRING                                  AS address
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS,
         LATERAL FLATTEN(input => "addresses") f
    WHERE TO_DATE(TO_TIMESTAMP_NTZ("block_timestamp"/1e6))
          BETWEEN '2017-10-01' AND '2017-10-31'
),

address_stats AS (              -- step 2: last date & total value per address
    SELECT
        address,
        MAX(tx_date)              AS latest_date,
        SUM(tx_value)             AS total_value
    FROM btc_oct_2017
    GROUP BY address
),

max_date AS (                   -- step 3: very latest date in Oct-2017
    SELECT MAX(latest_date) AS max_latest_date
    FROM address_stats
),

candidates AS (                 -- addresses whose final tx happened on that date
    SELECT s.*
    FROM address_stats s
    JOIN max_date m
      ON s.latest_date = m.max_latest_date
)

-- step 4: among those, pick the one with the greatest total transacted value
SELECT address
FROM   candidates
ORDER  BY total_value DESC
LIMIT  1;
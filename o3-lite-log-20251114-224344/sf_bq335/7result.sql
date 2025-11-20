WITH all_tx AS (   -- gather every Bitcoin input & output occurring in Oct-2017
    /* Inputs */
    SELECT
        TO_TIMESTAMP_NTZ("block_timestamp"/1000000)                                  AS ts,
        DATE_TRUNC('day', TO_TIMESTAMP_NTZ("block_timestamp"/1000000))               AS tx_date,
        "value"                                                                      AS value,
        addr.value::string                                                           AS address
    FROM CRYPTO.CRYPTO_BITCOIN.INPUTS,
         LATERAL FLATTEN(INPUT => "addresses") addr
    WHERE TO_TIMESTAMP_NTZ("block_timestamp"/1000000) >= '2017-10-01'
      AND TO_TIMESTAMP_NTZ("block_timestamp"/1000000) <  '2017-11-01'

    UNION ALL

    /* Outputs */
    SELECT
        TO_TIMESTAMP_NTZ("block_timestamp"/1000000)                                  AS ts,
        DATE_TRUNC('day', TO_TIMESTAMP_NTZ("block_timestamp"/1000000))               AS tx_date,
        "value"                                                                      AS value,
        addr.value::string                                                           AS address
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS,
         LATERAL FLATTEN(INPUT => "addresses") addr
    WHERE TO_TIMESTAMP_NTZ("block_timestamp"/1000000) >= '2017-10-01'
      AND TO_TIMESTAMP_NTZ("block_timestamp"/1000000) <  '2017-11-01'
),

/* Per-address statistics within Oct-2017 */
address_stats AS (
    SELECT
        address,
        MAX(tx_date)                        AS last_tx_date,     -- final transaction day
        SUM(value)                         AS total_value_oct    -- total value in the month
    FROM all_tx
    GROUP BY address
),

/* Latest calendar day on which any address transacted */
latest_date AS (
    SELECT MAX(last_tx_date) AS max_date
    FROM address_stats
),

/* Candidates: addresses whose final transaction was on that latest day */
candidates AS (
    SELECT a.*
    FROM address_stats  a
    JOIN latest_date    d
      ON a.last_tx_date = d.max_date
)

/* Pick the candidate with the greatest total value */
SELECT address
FROM   candidates
QUALIFY ROW_NUMBER() OVER (ORDER BY total_value_oct DESC) = 1;
WITH combined_tx AS (   -- 1. union INPUTS and OUTPUTS, expand the address array
    SELECT  
        TO_TIMESTAMP_NTZ("block_timestamp"/1e6)                 AS tx_ts ,
        "value"::NUMBER(38,9)                                   AS tx_value ,
        addr.value::STRING                                      AS address
    FROM CRYPTO.CRYPTO_BITCOIN.INPUTS , LATERAL FLATTEN(input => "addresses") addr
    
    UNION ALL
    
    SELECT  
        TO_TIMESTAMP_NTZ("block_timestamp"/1e6)                 AS tx_ts ,
        "value"::NUMBER(38,9)                                   AS tx_value ,
        addr.value::STRING                                      AS address
    FROM CRYPTO.CRYPTO_BITCOIN.OUTPUTS , LATERAL FLATTEN(input => "addresses") addr
) ,

oct_2017 AS (           -- 2. keep only transactions that happened in Oct-2017
    SELECT *
    FROM combined_tx
    WHERE tx_ts >= '2017-10-01'::TIMESTAMP
      AND tx_ts <  '2017-11-01'::TIMESTAMP
) ,

address_stats AS (      -- 3. for every address: its last-Oct-2017 tx time & total value in Oct
    SELECT 
        address ,
        MAX(tx_ts)                    AS final_tx_ts ,
        SUM(tx_value)                 AS total_oct_value
    FROM oct_2017
    GROUP BY address
) ,

latest_date AS (        -- 4. the latest “final transaction” date among all addresses
    SELECT MAX(final_tx_ts) AS max_final_ts
    FROM address_stats
) ,

latest_addresses AS (   -- 5. addresses whose final tx date equals that latest date
    SELECT a.*
    FROM address_stats a
    JOIN latest_date   l  ON a.final_tx_ts = l.max_final_ts
) 

-- 6. from those addresses pick the one(s) with the largest Oct-2017 value
SELECT  address ,
        final_tx_ts ,
        total_oct_value
FROM    (
        SELECT  *,
                RANK() OVER (ORDER BY total_oct_value DESC) AS rnk
        FROM latest_addresses
) 
WHERE rnk = 1;
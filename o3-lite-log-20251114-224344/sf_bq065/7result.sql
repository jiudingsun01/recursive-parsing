WITH ranked_requests AS (
    SELECT
        "oracle_request_id",
        "block_timestamp",
        TRY_PARSE_JSON("decoded_result")   AS decoded_v,
        TRY_PARSE_JSON("request")          AS request_v,
        ROW_NUMBER() OVER (
            ORDER BY TO_TIMESTAMP_TZ("block_timestamp") DESC
        ) AS rn
    FROM CRYPTO.CRYPTO_BAND."ORACLE_REQUESTS"
    WHERE TRY_PARSE_JSON("request"):oracle_script_id::NUMBER = 3        -- keep only script_id = 3
),
latest_ten AS (
    SELECT *
    FROM ranked_requests
    WHERE rn <= 10                                                       -- 10 most-recent requests
),
parsed_json AS (
    SELECT
        "oracle_request_id",
        "block_timestamp",
        TRY_PARSE_JSON(decoded_v:calldata::STRING) AS calldata_v,        -- parse inner calldata JSON
        TRY_PARSE_JSON(decoded_v:result::STRING)   AS result_v           -- parse inner result  JSON
    FROM latest_ten
)
SELECT
    p."block_timestamp",
    p."oracle_request_id",
    sym.VALUE::STRING                                            AS "symbol",
    ROUND(rates.VALUE::NUMBER / (p.calldata_v:"multiplier")::NUMBER, 4) AS "adjusted_rate"
FROM parsed_json p
     , LATERAL FLATTEN(input => p.calldata_v:"symbols") AS sym
     , LATERAL FLATTEN(input => p.result_v:"rates")   AS rates
WHERE sym.index = rates.index                                         -- align symbol with its rate
ORDER BY TO_TIMESTAMP_TZ(p."block_timestamp") DESC,
         p."oracle_request_id" DESC;
WITH recent_requests AS (   -- 1) take 10 most-recent oracle_script_id = 3 requests
    SELECT  *
    FROM    CRYPTO.CRYPTO_BAND.ORACLE_REQUESTS
    WHERE   PARSE_JSON("request"):"oracle_script_id"::NUMBER = 3
    ORDER BY TO_TIMESTAMP_NTZ("block_timestamp") DESC
    LIMIT   10
), parsed AS (               -- 2) parse the 1st-level JSON
    SELECT
        "block_timestamp",
        "oracle_request_id",
        PARSE_JSON("decoded_result")                    AS dec
    FROM recent_requests
), nested AS (               -- 3) parse the JSON strings that sit inside "decoded_result"
    SELECT
        "block_timestamp",
        "oracle_request_id",
        PARSE_JSON(dec:calldata::STRING)                AS calldata_json,
        PARSE_JSON(dec:result::STRING)                  AS result_json
    FROM parsed
), symbols AS (              -- 4) explode symbols, keep their position (index)
    SELECT
        n."block_timestamp",
        n."oracle_request_id",
        f.value::STRING          AS symbol,
        f.index                  AS idx,
        n.calldata_json:"multiplier"::NUMBER AS multiplier
    FROM   nested n,
           LATERAL FLATTEN(input => n.calldata_json:"symbols") f
), rates AS (                -- 5) explode rates, keep their position (index)
    SELECT
        n."block_timestamp",
        n."oracle_request_id",
        f.value::NUMBER         AS rate,
        f.index                 AS idx
    FROM   nested n,
           LATERAL FLATTEN(input => n.result_json:"rates") f
), paired AS (               -- 6) match each symbol with the rate at the same index
    SELECT
        s."block_timestamp",
        s."oracle_request_id",
        s.symbol,
        r.rate / s.multiplier   AS adjusted_rate
    FROM   symbols s
    JOIN   rates   r
           ON  s."oracle_request_id" = r."oracle_request_id"
           AND s.idx               = r.idx
)
SELECT
    "block_timestamp",
    "oracle_request_id",
    symbol,
    ROUND(adjusted_rate, 4) AS adjusted_rate
FROM   paired
ORDER BY TO_TIMESTAMP_NTZ("block_timestamp") DESC,
         "oracle_request_id"               DESC;
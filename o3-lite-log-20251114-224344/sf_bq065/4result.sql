WITH base AS (  -- convert the “request” column into real JSON first
    SELECT
        TO_TIMESTAMP_NTZ("block_timestamp")           AS ts,
        "oracle_request_id",
        PARSE_JSON("request")                         AS request_json,
        "decoded_result"
    FROM CRYPTO.CRYPTO_BAND.ORACLE_REQUESTS
),

filtered AS (   -- keep only the 10 latest requests whose oracle_script_id = 3
    SELECT
        ts,
        "oracle_request_id",
        "decoded_result":"calldata"::STRING  AS calldata_str,
        "decoded_result":"result"::STRING    AS result_str
    FROM base
    WHERE request_json:"oracle_script_id"::NUMBER = 3
    ORDER BY ts DESC
    LIMIT 10
),

parsed AS (     -- turn the embedded JSON strings into variants
    SELECT
        ts,
        "oracle_request_id",
        PARSE_JSON(calldata_str) AS calldata_json,
        PARSE_JSON(result_str)   AS result_json
    FROM filtered
),

exploded AS (   -- pair every symbol with the rate in the same position
    SELECT
        ts,
        "oracle_request_id",
        sym.value::STRING                               AS symbol,
        rate.value::NUMBER / calldata_json:"multiplier"::NUMBER   AS adjusted_rate
    FROM parsed,
         LATERAL FLATTEN(input => calldata_json:"symbols") sym,
         LATERAL FLATTEN(input => result_json:"rates")   rate
    WHERE sym.index = rate.index        -- ensure correct position-matching
)

SELECT
    TO_CHAR(ts, 'YYYY-MM-DD"T"HH24:MI:SS.FF3"Z"') AS "block_timestamp",
    "oracle_request_id",
    symbol,
    ROUND(adjusted_rate, 4)                       AS "adjusted_rate"
FROM exploded
ORDER BY ts DESC, "oracle_request_id" DESC, symbol;
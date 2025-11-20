WITH recent_requests AS (
    /* 1. Keep only oracle-script id = 3 and take the 10 most-recent requests */
    SELECT
        TO_TIMESTAMP_TZ("block_timestamp")                AS block_ts,
        "oracle_request_id",
        "decoded_result"
    FROM CRYPTO.CRYPTO_BAND."ORACLE_REQUESTS"
    WHERE ("request":"oracle_script_id")::NUMBER = 3
    ORDER BY block_ts DESC
    LIMIT 10
),
parsed AS (
    /* 2. Parse the JSON strings inside "decoded_result" */
    SELECT
        block_ts,
        "oracle_request_id",
        PARSE_JSON( ("decoded_result":"calldata")::STRING ) AS calldata_json,
        PARSE_JSON( ("decoded_result":"result")::STRING )   AS result_json
    FROM recent_requests
),
exploded AS (
    /* 3. Explode symbols array; match with rates array by position (index) */
    SELECT
        block_ts,
        "oracle_request_id",
        sym.value::STRING                         AS symbol,
        (result_json:"rates")[sym.index]::NUMBER
          / calldata_json:"multiplier"::NUMBER    AS adjusted_rate
    FROM parsed,
    LATERAL FLATTEN(input => calldata_json:"symbols") sym
)
SELECT
    TO_CHAR(block_ts, 'YYYY-MM-DD"T"HH24:MI:SS.FF3TZH:TZM') AS "BLOCK_TIMESTAMP",
    "oracle_request_id"                                     AS "ORACLE_REQUEST_ID",
    symbol                                                   AS "SYMBOL",
    ROUND(adjusted_rate, 4)                                  AS "ADJUSTED_RATE"
FROM exploded
ORDER BY block_ts DESC, "oracle_request_id", symbol;
WITH recent_requests AS (
    /* Get the 10 most-recent oracle requests whose oracle_script_id = 3 */
    SELECT
        TO_TIMESTAMP_NTZ("block_timestamp")                                AS block_ts,
        "oracle_request_id",
        PARSE_JSON("decoded_result")                                       AS dec_res,
        PARSE_JSON("request")                                              AS req_json
    FROM CRYPTO.CRYPTO_BAND.ORACLE_REQUESTS
    WHERE req_json:"oracle_script_id"::NUMBER = 3
    ORDER BY block_ts DESC
    LIMIT 10
), decoded AS (
    /* Inside decoded_result, both "calldata" and "result" are JSON strings; parse them */
    SELECT
        block_ts,
        "oracle_request_id",
        PARSE_JSON(dec_res:"calldata"::STRING) AS cal_json,
        PARSE_JSON(dec_res:"result"::STRING)   AS res_json
    FROM recent_requests
)
SELECT
    block_ts                                          AS "block_timestamp",
    "oracle_request_id"                               AS "oracle_request_id",
    sym.value::STRING                                 AS "symbol",
    (res_json:"rates"[sym.index]::NUMBER
     / cal_json:"multiplier"::NUMBER)                 AS "adjusted_rate"
FROM decoded,
     LATERAL FLATTEN(INPUT => cal_json:"symbols") sym
ORDER BY block_ts DESC;
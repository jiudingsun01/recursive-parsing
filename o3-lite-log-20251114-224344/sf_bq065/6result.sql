WITH latest AS (
    SELECT
        TRY_TO_TIMESTAMP_NTZ("block_timestamp")                       AS block_ts,
        "oracle_request_id",
        PARSE_JSON("decoded_result")                                   AS dr_json,
        PARSE_JSON("request")                                          AS req_json
    FROM
        CRYPTO.CRYPTO_BAND."ORACLE_REQUESTS"
    WHERE
        PARSE_JSON("request"):"oracle_script_id" = 3                  -- only script_id = 3
    ORDER BY
        TRY_TO_TIMESTAMP_NTZ("block_timestamp") DESC
    LIMIT 10
),
parsed AS (
    SELECT
        block_ts,
        "oracle_request_id",
        PARSE_JSON(dr_json:"calldata") AS calldata_json,
        PARSE_JSON(dr_json:"result")   AS result_json
    FROM
        latest
),
exploded AS (
    SELECT
        block_ts,
        "oracle_request_id",
        (calldata_json:"multiplier")::FLOAT                    AS multiplier,
        sym.value::STRING                                      AS symbol,
        rat.value::FLOAT                                       AS rate
    FROM
        parsed,
        LATERAL FLATTEN(INPUT => calldata_json:"symbols") sym,
        LATERAL FLATTEN(INPUT => result_json:"rates")   rat
    WHERE
        sym.index = rat.index                                  -- pair symbols with corresponding rates
)
SELECT
    block_ts                              AS "block_timestamp",
    "oracle_request_id",
    symbol                                 AS "symbol",
    ROUND(rate / NULLIF(multiplier, 0), 4) AS "adjusted_rate"
FROM
    exploded
ORDER BY
    block_ts DESC,
    "oracle_request_id" DESC;
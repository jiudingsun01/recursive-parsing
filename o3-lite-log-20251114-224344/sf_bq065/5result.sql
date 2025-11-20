WITH latest_requests AS (
    /* 1. Keep the 10 most-recent oracle requests whose oracle_script_id = 3 */
    SELECT
        r."block_timestamp",
        r."oracle_request_id",
        PARSE_JSON(r."decoded_result")           AS decoded_json
    FROM CRYPTO.CRYPTO_BAND."ORACLE_REQUESTS" r
    WHERE PARSE_JSON(r."request"):"oracle_script_id"::INT = 3
    ORDER BY TRY_TO_TIMESTAMP_TZ(r."block_timestamp") DESC
    LIMIT 10
), unpack AS (
    /* 2. Pull out calldata (symbols & multiplier) and result (rates) from the inner JSON strings */
    SELECT
        TRY_TO_TIMESTAMP_TZ(l."block_timestamp")                           AS ts,
        l."oracle_request_id",
        TRY_PARSE_JSON(l.decoded_json:"calldata"::STRING)                  AS calldata_json,
        TRY_PARSE_JSON(l.decoded_json:"result"::STRING)                    AS result_json
    FROM latest_requests l
), exploded AS (
    /* 3. Pair each symbol with the rate that sits at the same array index */
    SELECT
        u.ts,
        u."oracle_request_id",
        sym.value::STRING                             AS symbol,
        rts.value::NUMBER / (u.calldata_json:"multiplier"::NUMBER) AS adjusted_rate
    FROM unpack u,
         LATERAL FLATTEN(input => u.calldata_json:"symbols") sym,
         LATERAL FLATTEN(input => u.result_json:"rates")   rts
    WHERE sym.index = rts.index              -- ensure symbol and rate indices match
)
SELECT
    TO_VARCHAR(ts)          AS "block_timestamp",
    "oracle_request_id",
    symbol,
    ROUND(adjusted_rate, 4) AS "adjusted_rate"
FROM exploded
ORDER BY ts DESC, "oracle_request_id" DESC;
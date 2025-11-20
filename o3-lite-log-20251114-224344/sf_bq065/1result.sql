WITH recent_requests AS (
    SELECT *
    FROM CRYPTO.CRYPTO_BAND.ORACLE_REQUESTS
    WHERE "request":"oracle_script_id"::INT = 3
    ORDER BY "block_timestamp" DESC
    LIMIT 10
), parsed AS (
    SELECT
        "block_timestamp",
        "oracle_request_id",
        /*  "calldata" and "result" in decoded_result are JSON-encoded strings – parse them */
        PARSE_JSON("decoded_result":"calldata")        AS calldata_parsed,
        PARSE_JSON("decoded_result":"result")          AS result_parsed
    FROM recent_requests
)
SELECT
    p."block_timestamp"                             AS block_timestamp,
    p."oracle_request_id"                           AS oracle_request_id,
    s.value::STRING                                 AS symbol,
    ( p.result_parsed:"rates"[s.index]::NUMBER
      / p.calldata_parsed:"multiplier"::NUMBER )    AS adjusted_rate
FROM parsed p,
     LATERAL FLATTEN(input => p.calldata_parsed:"symbols") s   -- get each symbol with its position
ORDER BY p."block_timestamp" DESC, p."oracle_request_id", s.index;
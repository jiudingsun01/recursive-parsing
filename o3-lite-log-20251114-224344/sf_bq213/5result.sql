WITH ipc_codes AS (
    SELECT
        p."publication_number",
        SUBSTR(f.VALUE:"code"::STRING, 1, 4) AS "ipc4"
    FROM
        PATENTS.PATENTS.PUBLICATIONS AS p,
        LATERAL FLATTEN(input => p."ipc") AS f
    WHERE
        p."country_code" = 'US'
        AND p."kind_code" = 'B2'          -- granted US utility patents
        AND p."grant_date" BETWEEN 20220601 AND 20220831
        AND p."application_kind" = 'A'    -- utility (patent) applications
        AND f.VALUE:"code" IS NOT NULL
)
SELECT
    "ipc4",
    COUNT(DISTINCT "publication_number") AS "patent_count"
FROM
    ipc_codes
GROUP BY
    "ipc4"
ORDER BY
    "patent_count" DESC
LIMIT 1;
WITH ipc_flat AS (
    SELECT
        SUBSTR(f.value:"code"::STRING, 1, 4) AS "IPC4"
    FROM
        PATENTS.PATENTS.PUBLICATIONS p,
        LATERAL FLATTEN(INPUT => p."ipc") f
    WHERE
        p."country_code" = 'US'
        AND p."kind_code" = 'B2'
        AND p."grant_date" BETWEEN 20220601 AND 20220831
        AND f.value:"code" IS NOT NULL
)
SELECT
    "IPC4",
    COUNT(*) AS "PUBLICATION_COUNT"
FROM
    ipc_flat
GROUP BY
    "IPC4"
ORDER BY
    "PUBLICATION_COUNT" DESC
LIMIT 1;
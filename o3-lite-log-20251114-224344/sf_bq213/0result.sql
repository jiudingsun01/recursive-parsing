SELECT 
    ipc4,
    cnt AS publication_count
FROM (
    SELECT 
        SUBSTR(f.value:"code"::string, 1, 4) AS ipc4,
        COUNT(DISTINCT p."publication_number") AS cnt
    FROM "PATENTS"."PATENTS"."PUBLICATIONS" AS p
    CROSS JOIN LATERAL FLATTEN(input => p."ipc") AS f
    WHERE p."country_code" = 'US'
      AND p."kind_code" = 'B2'
      AND p."grant_date" BETWEEN 20220601 AND 20220831
      AND f.value:"code" IS NOT NULL
    GROUP BY ipc4
) AS ipc_counts
ORDER BY cnt DESC
LIMIT 1;
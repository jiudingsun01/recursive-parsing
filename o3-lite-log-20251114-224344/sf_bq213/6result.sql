SELECT
    ipc4 AS "IPC4_CODE",
    COUNT(*) AS "PUBLICATION_COUNT"
FROM (
    /* Unique publication–IPC4 pairs for US B2 utility patents
       granted between 1 Jun 2022 and 31 Aug 2022 */
    SELECT DISTINCT
        p."publication_number",
        SUBSTR(f.value:"code"::string, 1, 4) AS ipc4
    FROM PATENTS.PATENTS.PUBLICATIONS AS p,
         LATERAL FLATTEN(input => p."ipc") AS f
    WHERE p."country_code"      = 'US'
      AND p."kind_code"         = 'B2'
      AND p."application_kind"  = 'A'      -- utility patents
      AND p."grant_date" BETWEEN 20220601 AND 20220831
      AND f.value:"code" IS NOT NULL
) AS t
GROUP BY ipc4
ORDER BY "PUBLICATION_COUNT" DESC
LIMIT 1;
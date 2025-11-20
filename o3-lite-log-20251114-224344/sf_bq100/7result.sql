SELECT
    package,
    COUNT(*) AS frequency
FROM (
    SELECT
        REGEXP_REPLACE(FL.VALUE::STRING,
                       '^[[:space:]]*"([^"]+)".*$',
                       '\\1') AS package
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS,
         LATERAL FLATTEN(INPUT => SPLIT("content", '\n')) FL
    WHERE REGEXP_LIKE(FL.VALUE::STRING, '^[[:space:]]*"[^"]+"')
) AS derived
WHERE package IS NOT NULL
  AND package <> ''
GROUP BY package
ORDER BY frequency DESC
LIMIT 10;
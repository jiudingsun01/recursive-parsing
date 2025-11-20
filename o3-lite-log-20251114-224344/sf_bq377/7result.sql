WITH json_files AS (
    SELECT
        "content"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE "sample_path" ILIKE '%composer.json%'              -- typical file holding a "require" section
       OR "content"     ILIKE '%"require"%'
),
parsed AS (
    SELECT
        TRY_PARSE_JSON("content") AS js
    FROM json_files
    WHERE TRY_PARSE_JSON("content") IS NOT NULL              -- keep only valid JSON texts
),
require_pkgs AS (
    SELECT
        f.key::STRING AS package_name
    FROM parsed,
         LATERAL FLATTEN(input => js:"require") f            -- iterate over keys inside "require" object
)
SELECT
    package_name,
    COUNT(*) AS frequency
FROM require_pkgs
GROUP BY package_name
ORDER BY frequency DESC;
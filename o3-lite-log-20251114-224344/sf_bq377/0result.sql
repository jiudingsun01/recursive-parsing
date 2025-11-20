WITH json_files AS (
    SELECT
        TRY_PARSE_JSON("content") AS json_content
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE "sample_path" ILIKE '%.json'        -- only JSON-formatted files
      AND "content"    ILIKE '%"require"%'    -- must mention a "require" section
),
flattened_require AS (
    SELECT
        f.key::TEXT AS package_name            -- package names are the keys inside "require"
    FROM json_files
    , LATERAL FLATTEN(input => json_content:"require") AS f
)
SELECT
    package_name,
    COUNT(*) AS frequency
FROM flattened_require
GROUP BY package_name
ORDER BY frequency DESC, package_name;
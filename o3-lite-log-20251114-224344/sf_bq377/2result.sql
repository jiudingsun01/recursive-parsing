WITH json_files AS (
    SELECT
        TRY_PARSE_JSON("content") AS j
    FROM
        GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE
        LOWER("sample_path") LIKE '%composer.json'
),
require_packages AS (
    SELECT
        f.value::STRING AS package_name
    FROM
        json_files
        , LATERAL FLATTEN(INPUT => OBJECT_KEYS(j:"require")) f
)
SELECT
    package_name,
    COUNT(*) AS frequency
FROM
    require_packages
GROUP BY
    package_name
ORDER BY
    frequency DESC;
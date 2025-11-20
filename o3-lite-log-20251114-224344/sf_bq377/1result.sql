WITH "JSON_FILES" AS (
    SELECT
        "content",
        "sample_path"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE LOWER("sample_path") LIKE '%composer.json'          -- typical file that contains a "require" section
          AND TRY_PARSE_JSON("content") IS NOT NULL           -- keep only valid JSON files
), "PARSED" AS (
    SELECT
        TRY_PARSE_JSON("content") AS "json_data"
    FROM "JSON_FILES"
), "REQUIRE_PACKAGES" AS (
    SELECT
        VALUE::STRING AS "package_name"
    FROM "PARSED",
         LATERAL FLATTEN(input => OBJECT_KEYS("json_data":"require"))      -- get each package key
    WHERE "json_data":"require" IS NOT NULL
)
SELECT
    "package_name",
    COUNT(*) AS "frequency"
FROM "REQUIRE_PACKAGES"
GROUP BY "package_name"
ORDER BY "frequency" DESC;
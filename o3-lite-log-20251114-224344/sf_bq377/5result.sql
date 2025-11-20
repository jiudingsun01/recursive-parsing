WITH "json_files" AS (
    SELECT
        "content"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE "sample_path" ILIKE '%composer.json'          -- typical file that contains a "require" section
      AND TRY_PARSE_JSON("content") IS NOT NULL         -- keep only valid JSON text
), "packages" AS (
    SELECT
        f.value::string AS "package_name"
    FROM "json_files",
         LATERAL FLATTEN( input => TRY_PARSE_JSON("content"):require ) f   -- expand keys in "require" object
)
SELECT
    "package_name",
    COUNT(*) AS "frequency"
FROM "packages"
GROUP BY "package_name"
ORDER BY "frequency" DESC;
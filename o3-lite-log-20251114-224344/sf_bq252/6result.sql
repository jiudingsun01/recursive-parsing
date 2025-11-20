WITH "SWIFT_FILES" AS (
    SELECT "id",
           "copies"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE "binary" = FALSE
      AND LOWER("sample_path") LIKE '%.swift'
),
"MAX_COPIES" AS (
    SELECT MAX("copies") AS "max_copies"
    FROM "SWIFT_FILES"
),
"TARGET_FILE_IDS" AS (
    SELECT DISTINCT sf."id"
    FROM "SWIFT_FILES" sf
    JOIN "MAX_COPIES" mc
      ON sf."copies" = mc."max_copies"
),
"REPOS_WITH_TARGET_FILE" AS (
    SELECT DISTINCT "sample_repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE "id" IN (SELECT "id" FROM "TARGET_FILE_IDS")
)
SELECT MIN("sample_repo_name") AS "REPO_NAME"
FROM "REPOS_WITH_TARGET_FILE";
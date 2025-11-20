WITH swift_files AS (
    SELECT
        *
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE "binary" = FALSE
      AND LOWER("sample_path") LIKE '%.swift'
),
max_copies AS (
    SELECT MAX("copies") AS max_copies
    FROM swift_files
)
SELECT
    sf."sample_repo_name" AS "repository_name"
FROM swift_files sf
JOIN max_copies mc
  ON sf."copies" = mc.max_copies
LIMIT 1;
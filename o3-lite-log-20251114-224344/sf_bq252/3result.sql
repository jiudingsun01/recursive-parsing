WITH swift_non_binary AS (
    SELECT
        "id",
        "copies",
        "sample_repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE "binary" = FALSE
      AND LOWER("sample_path") LIKE '%.swift'
),
max_copies AS (
    SELECT MAX("copies") AS max_copies
    FROM swift_non_binary
)
SELECT
    "sample_repo_name"
FROM swift_non_binary
WHERE "copies" = (SELECT max_copies FROM max_copies)
ORDER BY "sample_repo_name"
LIMIT 1;
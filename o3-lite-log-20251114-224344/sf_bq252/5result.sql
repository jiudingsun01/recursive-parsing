WITH swift_files AS (
    /* 1.  Keep only non-binary Swift files */
    SELECT
        "id",
        "copies",
        "sample_repo_name",
        ROW_NUMBER() OVER (PARTITION BY "id" ORDER BY "copies" DESC) AS rn_per_id
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE
        "binary" = FALSE
        AND LOWER("sample_path") LIKE '%.swift'
),
unique_swift_files AS (
    /* 2.  Ensure each file is represented once (unique by ID) */
    SELECT *
    FROM swift_files
    WHERE rn_per_id = 1
),
ranked_files AS (
    /* 3.  Rank files by number of copies (most-copied first) */
    SELECT
        "sample_repo_name",
        "copies",
        RANK() OVER (ORDER BY "copies" DESC) AS copies_rank
    FROM unique_swift_files
)
SELECT
    "sample_repo_name"
FROM ranked_files
WHERE copies_rank = 1
LIMIT 1;
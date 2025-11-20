WITH shell_repos AS (
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE "language":"Shell" IS NOT NULL          -- repositories that contain the Shell language
),
apache_repos AS (
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LICENSES
    WHERE LOWER("license") = 'apache-2.0'         -- repositories with Apache-2.0 license
),
target_repos AS (
    SELECT DISTINCT s."repo_name"
    FROM shell_repos s
    INNER JOIN apache_repos a
            ON s."repo_name" = a."repo_name"      -- repos that satisfy both conditions
)
SELECT COUNT(*) AS "commit_message_count"
FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS c
WHERE c."repo_name" IN (SELECT "repo_name" FROM target_repos)
  AND LENGTH(c."message") > 5
  AND LENGTH(c."message") < 10000
  AND NOT (LOWER(TRIM(c."message")) LIKE 'merge%'   -- exclude messages starting with 'merge'
           OR LOWER(TRIM(c."message")) LIKE 'update%'  -- exclude messages starting with 'update'
           OR LOWER(TRIM(c."message")) LIKE 'test%');  -- exclude messages starting with 'test'
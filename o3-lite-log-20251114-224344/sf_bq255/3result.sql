WITH shell_repos AS (
    -- Repositories that include “Shell” in their detected languages
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE "language"::STRING ILIKE '%"shell"%'
),
apache_repos AS (
    -- Repositories whose declared licence is exactly “apache-2.0”
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LICENSES
    WHERE LOWER("license") = 'apache-2.0'
),
eligible_repos AS (
    -- Repositories that satisfy BOTH conditions
    SELECT DISTINCT s."repo_name"
    FROM shell_repos s
    JOIN apache_repos a
      ON s."repo_name" = a."repo_name"
)
SELECT COUNT(*) AS "commit_message_count"
FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS c
JOIN eligible_repos r
  ON c."repo_name" = r."repo_name"
WHERE LENGTH(c."message") > 5
  AND LENGTH(c."message") < 10000
  AND NOT REGEXP_LIKE(LOWER(c."message"), '^(merge|update|test)\b');
WITH
-- Repositories whose language data mentions "Shell"
lang_repos AS (
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE LOWER(CAST("language" AS STRING)) LIKE '%shell%'
),
-- Repositories licensed under apache-2.0
licensed_repos AS (
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LICENSES
    WHERE LOWER("license") = 'apache-2.0'
),
-- Intersection of both conditions
target_repos AS (
    SELECT l."repo_name"
    FROM lang_repos l
    INNER JOIN licensed_repos r
      ON l."repo_name" = r."repo_name"
)
SELECT COUNT(*) AS "commit_message_count"
FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS c
WHERE c."repo_name" IN (SELECT "repo_name" FROM target_repos)
  AND LENGTH(c."message") BETWEEN 6 AND 9999
  AND NOT ILIKE(LTRIM(c."message"), 'merge%')
  AND NOT ILIKE(LTRIM(c."message"), 'update%')
  AND NOT ILIKE(LTRIM(c."message"), 'test%');
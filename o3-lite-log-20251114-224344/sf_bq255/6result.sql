WITH lang_repos AS (
    /* Repositories that contain 'Shell' among their listed languages */
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE LOWER(CAST("language" AS STRING)) LIKE '%shell%'
),
licensed_repos AS (
    /* Repositories whose license is Apache-2.0 */
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LICENSES
    WHERE LOWER("license") = 'apache-2.0'
),
target_repos AS (
    /* Repositories that satisfy BOTH the language and license conditions */
    SELECT lr."repo_name"
    FROM lang_repos lr
    INNER JOIN licensed_repos lcr
        ON lr."repo_name" = lcr."repo_name"
)
SELECT COUNT(*) AS "COMMIT_MESSAGE_COUNT"
FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS sc
JOIN target_repos tr
  ON sc."repo_name" = tr."repo_name"
WHERE LENGTH(sc."message") > 5
  AND LENGTH(sc."message") < 10000
  AND NOT REGEXP_LIKE(sc."message", '^\\s*(merge|update|test)\\b', 'i');
WITH lang_flat AS (
    /* Expand the languages array for each repo and keep bytes per language */
    SELECT
        l."repo_name"                          AS repo_name,
        f.value:"name"::STRING                 AS language,
        f.value:"bytes"::NUMBER                AS bytes
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.LANGUAGES l,
         LATERAL FLATTEN(INPUT => l."language") f
),
primary_language_per_repo AS (
    /* Keep only the language with the most bytes for each repo */
    SELECT
        repo_name,
        language,
        ROW_NUMBER() OVER (
            PARTITION BY repo_name
            ORDER BY bytes DESC
        ) AS rn
    FROM lang_flat
),
repos_with_primary_language AS (
    SELECT
        repo_name,
        language
    FROM primary_language_per_repo
    WHERE rn = 1
),
pull_request_events_20230118 AS (
    /* PullRequestEvents on 18-Jan-2023 */
    SELECT
        e."repo":"name"::STRING AS repo_name
    FROM GITHUB_REPOS_DATE.DAY."_20230118" e
    WHERE e."type" = 'PullRequestEvent'
)
SELECT
    r.language                             AS "language",
    COUNT(*)                               AS "pull_request_event_count"
FROM pull_request_events_20230118 e
JOIN repos_with_primary_language r
  ON e.repo_name = r.repo_name
GROUP BY r.language
HAVING COUNT(*) >= 5
ORDER BY COUNT(*) DESC;
WITH python_repos AS (
    /* Repositories that contain Python code */
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE LOWER(CAST("language" AS STRING)) LIKE '%python%'
), commits_2016 AS (
    /* All commits in 2016 made to those Python repositories */
    SELECT 
        "repo_name",
        TO_TIMESTAMP("author":"time_sec") AS commit_ts
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS
    WHERE "repo_name" IN (SELECT "repo_name" FROM python_repos)
          AND EXTRACT(year FROM TO_TIMESTAMP("author":"time_sec")) = 2016
)
SELECT 
    ROUND(COUNT(*) / 12.0, 4) AS "average_commits_per_month_2016"
FROM commits_2016;
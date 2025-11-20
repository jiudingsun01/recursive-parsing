WITH python_repos AS (   -- repositories that contain Python code
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE LOWER("language"::string) LIKE '%python%'
), commits_2016 AS (      -- commits in 2016 for those repositories
    SELECT
        "repo_name",
        TO_TIMESTAMP_LTZ(("author":"time_sec"::NUMBER)) AS commit_ts
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS
    WHERE "repo_name" IN (SELECT "repo_name" FROM python_repos)
      AND "author":"time_sec" IS NOT NULL
      AND EXTRACT(YEAR FROM TO_TIMESTAMP_LTZ(("author":"time_sec"::NUMBER))) = 2016
), monthly_counts AS (    -- number of commits per month
    SELECT
        DATE_TRUNC('month', commit_ts) AS commit_month,
        COUNT(*) AS commits_in_month
    FROM commits_2016
    GROUP BY commit_month
)
SELECT
    ROUND(AVG(commits_in_month), 4) AS "avg_commits_per_month_2016"
FROM monthly_counts;
WITH python_repos AS (   -- repositories that contain Python code
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE LOWER(TO_VARCHAR("language")) LIKE '%python%'
),
commits_all AS (        -- all commits from the Python repositories
    SELECT
        c."repo_name",
        TO_TIMESTAMP_NTZ( (c."author":"date")::NUMBER / 1000000 ) AS author_ts
    FROM GITHUB_REPOS.GITHUB_REPOS."SAMPLE_COMMITS" c
    JOIN python_repos p
      ON c."repo_name" = p."repo_name"
),
commits_2016 AS (       -- restrict to commits made in calendar year 2016
    SELECT *
    FROM commits_all
    WHERE author_ts >= '2016-01-01'::DATE
      AND author_ts <  '2017-01-01'::DATE
)
SELECT
    ROUND( COUNT(*) / 12.0 , 4 ) AS "avg_commits_per_month_2016"
FROM commits_2016;
WITH python_repos AS (               -- 1. repos that contain Python code
    SELECT DISTINCT
           "repo_name"
    FROM   GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE  "language":"Python" IS NOT NULL             -- object/variant form
       OR  LOWER("language"::string) LIKE '%python%'   -- string/array fallback
),
commits_2016 AS (                    -- 2. commits in 2016 coming from those repos
    SELECT
        DATE_TRUNC('month',
                   TO_TIMESTAMP_NTZ( ("author":"time_sec")::INTEGER )
        ) AS month_start
    FROM   GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS sc
    JOIN   python_repos pr
      ON   sc."repo_name" = pr."repo_name"
    WHERE  YEAR( TO_TIMESTAMP_NTZ( ("author":"time_sec")::INTEGER ) ) = 2016
),
monthly_counts AS (                  -- 3. count commits per month
    SELECT
        month_start,
        COUNT(*) AS commit_count
    FROM   commits_2016
    GROUP BY month_start
),
months_2016 AS (                     -- 4. generate all 12 months of 2016
    SELECT DATE_TRUNC('month',
           DATEADD(month, seq4(), '2016-01-01')
           ) AS month_start
    FROM   TABLE(GENERATOR(ROWCOUNT => 12))
)
-- 5. compute average commits per month (counting months with zero commits)
SELECT
    ROUND(AVG(COALESCE(mc.commit_count, 0)), 4) AS avg_commits_per_month_2016
FROM
    months_2016 m
LEFT JOIN
    monthly_counts mc
ON  m.month_start = mc.month_start;
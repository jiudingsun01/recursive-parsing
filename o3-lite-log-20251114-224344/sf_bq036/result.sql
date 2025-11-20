WITH python_repos AS (  -- 1. Repositories that contain Python code
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE LOWER("language"::STRING) LIKE '%python%'
),

commits_2016 AS (       -- 2. All commits in 2016 from those repos
    SELECT
        DATE_TRUNC('month',
                   TO_TIMESTAMP(("author":"date"::NUMBER) / 1000000)
        ) AS "commit_month"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS AS sc
    JOIN python_repos AS pr
      ON sc."repo_name" = pr."repo_name"
    WHERE TO_TIMESTAMP(("author":"date"::NUMBER) / 1000000) >= '2016-01-01'
      AND TO_TIMESTAMP(("author":"date"::NUMBER) / 1000000) <  '2017-01-01'
),

monthly_counts AS (     -- 3. Count commits per month
    SELECT
        "commit_month",
        COUNT(*) AS "commits_in_month"
    FROM commits_2016
    GROUP BY "commit_month"
),

all_months AS (         -- 4. Ensure all 12 months of 2016 are represented
    SELECT DATE_TRUNC('month', DATEADD(month, seq4(), '2016-01-01'::DATE)) AS "commit_month"
    FROM TABLE(GENERATOR(ROWCOUNT => 12))
),

monthly_complete AS (   -- 5. Combine counts with zero-filled months
    SELECT
        am."commit_month",
        COALESCE(mc."commits_in_month", 0) AS "commits_in_month"
    FROM all_months AS am
    LEFT JOIN monthly_counts AS mc
      ON am."commit_month" = mc."commit_month"
)

-- 6. Compute the average commits per month (over all 12 months)
SELECT 
    AVG("commits_in_month")::NUMBER(38,4) AS "average_commits_per_month"
FROM monthly_complete;
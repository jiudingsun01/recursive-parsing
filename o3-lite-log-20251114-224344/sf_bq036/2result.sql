WITH python_repos AS (
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE LOWER("language") LIKE '%python%'          -- repositories containing Python code
), commits_2016 AS (
    SELECT 
        TO_CHAR(
            DATEADD(
                'second',               -- convert epoch seconds to timestamp
                ("author":"time_sec")::NUMBER, 
                '1970-01-01'
            ), 
            'YYYY-MM'                  -- keep only year-month
        ) AS year_month
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS AS sc
    JOIN python_repos AS pr
      ON pr."repo_name" = sc."repo_name"
    WHERE DATE_PART(
              'year', 
              DATEADD('second', ("author":"time_sec")::NUMBER, '1970-01-01')
          ) = 2016                       -- restrict to year 2016
), monthly_counts AS (
    SELECT 
        year_month, 
        COUNT(*) AS commits_in_month     -- total commits per month
    FROM commits_2016
    GROUP BY year_month
)
SELECT 
    AVG(commits_in_month) AS avg_commits_per_month   -- average commits per month in 2016
FROM monthly_counts;
WITH python_repos AS (
    /* Repositories that list Python among their languages */
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
    WHERE LOWER( TO_VARCHAR("language") ) LIKE '%python%'
),
commits_2016 AS (
    /* All commits in 2016 coming from repositories that contain Python code */
    SELECT 
        TO_TIMESTAMP(("author":"time_sec"::int)) AS commit_ts
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS AS c
    JOIN python_repos AS pr
      ON c."repo_name" = pr."repo_name"
    WHERE YEAR(TO_TIMESTAMP(("author":"time_sec"::int))) = 2016
)
SELECT 
    ROUND( COUNT(*)::FLOAT / 12 , 4 ) AS "AVG_COMMITS_PER_MONTH_2016"
FROM commits_2016;
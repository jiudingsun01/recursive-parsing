WITH python_repos AS (
    /* Repositories that list Python as one of their languages */
    SELECT DISTINCT
           "repo_name"
    FROM   GITHUB_REPOS.GITHUB_REPOS.LANGUAGES,
           LATERAL FLATTEN(input => "language") f
    WHERE  LOWER(COALESCE(f.value:"name"::string,
                          f.value::string)) = 'python'
),
commits_2016 AS (
    /* All commits in 2016 made to Python repositories */
    SELECT
        DATE_TRUNC('month',
                   TO_TIMESTAMP(("author":"date"::number) / 1000000)) AS commit_month
    FROM   GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS c
    JOIN   python_repos pr
           ON c."repo_name" = pr."repo_name"
    WHERE  EXTRACT(year FROM TO_TIMESTAMP(("author":"date"::number) / 1000000)) = 2016
),
monthly_counts AS (
    /* Number of commits per month */
    SELECT
        commit_month,
        COUNT(*) AS monthly_commit_count
    FROM   commits_2016
    GROUP  BY commit_month
)
SELECT
    ROUND(AVG(monthly_commit_count), 4) AS avg_commits_per_month_2016
FROM   monthly_counts;
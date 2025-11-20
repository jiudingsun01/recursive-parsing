WITH april22_stats AS (
    /* Aggregate April 2022 events for each repository */
    SELECT
        ("repo":"name")::string                                   AS repo_name,
        COUNT(DISTINCT CASE WHEN "type" = 'WatchEvent' THEN ("actor":"id")::string END) AS watch_count,
        SUM(CASE WHEN "type" IN ('IssuesEvent','IssueCommentEvent') THEN 1 ELSE 0 END) AS issue_count,
        SUM(CASE WHEN "type" = 'ForkEvent' THEN 1 ELSE 0 END)                          AS fork_count
    FROM GITHUB_REPOS_DATE.MONTH._202204
    WHERE "public" = TRUE
      AND "type" IN ('WatchEvent','IssuesEvent','IssueCommentEvent','ForkEvent')
    GROUP BY 1
), licensed_repos AS (
    /* Repositories with one of the required licenses */
    SELECT "repo_name" AS repo_name
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.LICENSES
    WHERE LOWER("license") IN ('artistic-2.0','isc','mit','apache-2.0')
), python_repos AS (
    /* Repositories that have at least one .py file on the master branch */
    SELECT DISTINCT "repo_name" AS repo_name
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_FILES
    WHERE "ref" = 'refs/heads/master'
      AND LOWER("path") LIKE '%.py'
)
SELECT
    a.repo_name,
    (COALESCE(a.watch_count,0) + COALESCE(a.issue_count,0) + COALESCE(a.fork_count,0)) AS activity_score
FROM april22_stats  a
JOIN licensed_repos l ON a.repo_name = l.repo_name
JOIN python_repos   p ON a.repo_name = p.repo_name
ORDER BY activity_score DESC
LIMIT 1;
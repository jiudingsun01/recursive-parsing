WITH month_events AS (
    SELECT
        "repo":"name"::STRING AS repo_name,
        1                     AS activity
    FROM GITHUB_REPOS_DATE.MONTH."_202204"
    WHERE "type" IN ('ForkEvent', 'IssuesEvent', 'WatchEvent')
), repo_activity AS (
    SELECT
        repo_name,
        COUNT(*) AS total_activity
    FROM month_events
    GROUP BY repo_name
), licensed_repos AS (
    SELECT
        ra.repo_name,
        ra.total_activity
    FROM repo_activity AS ra
    JOIN GITHUB_REPOS_DATE.GITHUB_REPOS.LICENSES AS lic
      ON ra.repo_name = lic."repo_name"
    WHERE lic."license" IS NOT NULL
)
SELECT
    repo_name
FROM licensed_repos
ORDER BY total_activity DESC
LIMIT 1;
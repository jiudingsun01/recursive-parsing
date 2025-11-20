WITH filtered_events AS (
    SELECT
        f."repo":"name"::string AS repo_name
    FROM GITHUB_REPOS_DATE.MONTH."_202204" AS f
    WHERE f."type" IN ('ForkEvent', 'IssuesEvent', 'WatchEvent')
),
event_totals AS (
    SELECT
        repo_name,
        COUNT(*) AS total_activity
    FROM filtered_events
    GROUP BY repo_name
)
SELECT
    et.repo_name,
    et.total_activity AS combined_forks_issues_watches_events
FROM event_totals et
JOIN GITHUB_REPOS_DATE.GITHUB_REPOS."LICENSES" lic
    ON et.repo_name = lic."repo_name"
WHERE lic."license" IS NOT NULL
ORDER BY et.total_activity DESC
LIMIT 1;
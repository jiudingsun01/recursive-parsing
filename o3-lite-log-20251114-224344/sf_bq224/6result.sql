WITH april_events AS (
    SELECT 
        ("repo":"name")::STRING AS repo_name,
        COUNT(*)               AS combined_total
    FROM GITHUB_REPOS_DATE.MONTH."_202204"
    WHERE "type" IN ('ForkEvent', 'IssuesEvent', 'WatchEvent')
    GROUP BY ("repo":"name")::STRING
),
licensed_repos AS (
    SELECT 
        "repo_name"
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.LICENSES
    WHERE "license" IS NOT NULL
)
SELECT 
    a.repo_name,
    a.combined_total
FROM april_events a
JOIN licensed_repos l
      ON a.repo_name = l."repo_name"
ORDER BY a.combined_total DESC
LIMIT 1;
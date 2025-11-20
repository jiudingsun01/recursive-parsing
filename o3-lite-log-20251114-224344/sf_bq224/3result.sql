WITH april_events AS (
    SELECT
        "repo":"name"::string                             AS repo_name,
        "type",
        PARSE_JSON("payload"):"action"::string            AS action
    FROM GITHUB_REPOS_DATE.MONTH."_202204"
    WHERE "type" IN ('ForkEvent', 'WatchEvent', 'IssuesEvent')
),
relevant_events AS (
    SELECT
        repo_name
    FROM april_events
    WHERE "type" IN ('ForkEvent', 'WatchEvent')
          OR ("type" = 'IssuesEvent' AND LOWER(action) = 'opened')
),
event_counts AS (
    SELECT
        repo_name,
        COUNT(*) AS total_events
    FROM relevant_events
    GROUP BY repo_name
)
SELECT
    ec.repo_name,
    ec.total_events AS combined_forks_issues_watches
FROM event_counts ec
JOIN GITHUB_REPOS_DATE.GITHUB_REPOS.LICENSES lic
      ON ec.repo_name = lic."repo_name"
WHERE lic."license" IS NOT NULL          -- only repositories that have an approved license listed
ORDER BY
    ec.total_events DESC
LIMIT 1;
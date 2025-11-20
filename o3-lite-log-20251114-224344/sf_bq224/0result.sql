WITH april_events AS (
    SELECT
        ("repo":"name")::string AS repo_name,
        "type"
    FROM
        GITHUB_REPOS_DATE.MONTH."_202204"
),
event_counts AS (
    SELECT
        repo_name,
        SUM(CASE WHEN "type" = 'ForkEvent'   THEN 1 ELSE 0 END) AS forks,
        SUM(CASE WHEN "type" = 'IssuesEvent' THEN 1 ELSE 0 END) AS issues,
        SUM(CASE WHEN "type" = 'WatchEvent'  THEN 1 ELSE 0 END) AS watches
    FROM
        april_events
    GROUP BY
        repo_name
),
totals AS (
    SELECT
        repo_name,
        (forks + issues + watches) AS total_activity
    FROM
        event_counts
),
licensed_repos AS (
    SELECT
        "repo_name" AS repo_name
    FROM
        GITHUB_REPOS_DATE.GITHUB_REPOS.LICENSES
    WHERE
        "license" IS NOT NULL
)
SELECT
    t.repo_name,
    t.total_activity AS combined_forks_issues_watches
FROM
    totals t
JOIN
    licensed_repos l
      ON t.repo_name = l.repo_name
ORDER BY
    t.total_activity DESC
LIMIT 1;
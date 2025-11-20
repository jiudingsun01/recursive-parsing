WITH april_events AS (
    -- April 2022 event records
    SELECT
        "type"                                                             AS event_type,
        "repo":"name"::STRING                                              AS repo_name
    FROM
        GITHUB_REPOS_DATE.MONTH."_202204"
), counted AS (
    -- Flag counts for forks, issues, and watches
    SELECT
        repo_name,
        CASE WHEN event_type = 'ForkEvent'   THEN 1 ELSE 0 END AS fork_cnt,
        CASE WHEN event_type = 'IssuesEvent' THEN 1 ELSE 0 END AS issue_cnt,
        CASE WHEN event_type = 'WatchEvent'  THEN 1 ELSE 0 END AS watch_cnt
    FROM april_events
    WHERE event_type IN ('ForkEvent','IssuesEvent','WatchEvent')
), aggregated AS (
    -- Sum counts per repository
    SELECT
        repo_name,
        SUM(fork_cnt)   AS forks,
        SUM(issue_cnt)  AS issues,
        SUM(watch_cnt)  AS watches,
        SUM(fork_cnt + issue_cnt + watch_cnt) AS total_activity
    FROM counted
    GROUP BY repo_name
)
SELECT
    a.repo_name,
    a.total_activity
FROM
    aggregated a
JOIN
    GITHUB_REPOS_DATE.GITHUB_REPOS.LICENSES l
        ON l."repo_name" = a.repo_name           -- only repos with a license entry
WHERE
    l."license" IS NOT NULL                     -- approved license present
QUALIFY
    ROW_NUMBER() OVER (ORDER BY a.total_activity DESC) = 1;
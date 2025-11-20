WITH watch_events AS (
    SELECT
        ("repo":"name")::STRING   AS "REPO_NAME",
        ("actor":"login")::STRING AS "WATCHER"
    FROM GITHUB_REPOS_DATE.YEAR."_2017"
    WHERE "type" = 'WatchEvent'
),
watch_counts AS (
    SELECT
        "REPO_NAME",
        COUNT(DISTINCT "WATCHER") AS "DISTINCT_WATCHERS"
    FROM watch_events
    GROUP BY "REPO_NAME"
    HAVING COUNT(DISTINCT "WATCHER") > 300
),
top_two AS (
    SELECT
        "REPO_NAME",
        "DISTINCT_WATCHERS"
    FROM watch_counts
    ORDER BY "DISTINCT_WATCHERS" DESC
    LIMIT 2
)
SELECT
    t."REPO_NAME",
    t."DISTINCT_WATCHERS"
FROM top_two t
JOIN (
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_FILES
) f
ON f."repo_name" = t."REPO_NAME";
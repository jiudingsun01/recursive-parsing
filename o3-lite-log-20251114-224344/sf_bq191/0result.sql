WITH watch_counts AS (
    SELECT
        "repo":"name"::STRING                         AS "REPO_NAME",
        COUNT(DISTINCT "actor":"login"::STRING)       AS DISTINCT_WATCHER_COUNT
    FROM GITHUB_REPOS_DATE.YEAR._2017
    WHERE "type" = 'WatchEvent'
    GROUP BY "REPO_NAME"
    HAVING COUNT(DISTINCT "actor":"login"::STRING) > 300
)
SELECT
    w."REPO_NAME",
    w.DISTINCT_WATCHER_COUNT
FROM watch_counts w
JOIN (
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_FILES
) s
  ON w."REPO_NAME" = s."repo_name"
ORDER BY w.DISTINCT_WATCHER_COUNT DESC
LIMIT 2;
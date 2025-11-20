WITH watch_counts AS (
    SELECT
        "repo":"name"::string       AS "REPO_NAME",
        COUNT(DISTINCT "actor":"id"::string) AS "WATCHER_COUNT"
    FROM GITHUB_REPOS_DATE.YEAR."_2017"
    WHERE "type" = 'WatchEvent'
    GROUP BY "REPO_NAME"
    HAVING COUNT(DISTINCT "actor":"id"::string) > 300
)
SELECT
    wc."REPO_NAME",
    wc."WATCHER_COUNT"
FROM watch_counts wc
JOIN (
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_FILES
) sf
  ON sf."repo_name" = wc."REPO_NAME"
ORDER BY
    wc."WATCHER_COUNT" DESC
LIMIT 2;
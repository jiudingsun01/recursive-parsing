WITH watch_events_2017 AS (
    -- 1. Extract repo name and watcher (actor login) from 2017 WatchEvent rows
    SELECT
        "repo":"name"::string      AS repo_name,
        "actor":"login"::string    AS watcher_login
    FROM GITHUB_REPOS_DATE.YEAR."_2017"
    WHERE "type" = 'WatchEvent'
),
repo_watcher_counts AS (
    -- 2. Count distinct watchers per repo
    SELECT
        repo_name,
        COUNT(DISTINCT watcher_login) AS watcher_count
    FROM watch_events_2017
    GROUP BY repo_name
    HAVING COUNT(DISTINCT watcher_login) > 300          -- only repos with > 300 distinct watchers
),
top_repos AS (
    -- 3. Order by watcher count desc and pick top 2
    SELECT
        repo_name,
        watcher_count
    FROM repo_watcher_counts
    ORDER BY watcher_count DESC
    LIMIT 2
)
-- 4. Join with SAMPLE_FILES to ensure repos exist there
SELECT
    t.repo_name,
    t.watcher_count
FROM top_repos AS t
JOIN GITHUB_REPOS_DATE.GITHUB_REPOS."SAMPLE_FILES" AS sf
      ON t.repo_name = sf."repo_name"
GROUP BY
    t.repo_name,
    t.watcher_count
ORDER BY
    t.watcher_count DESC;
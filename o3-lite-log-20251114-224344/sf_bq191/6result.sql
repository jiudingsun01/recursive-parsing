WITH watch_counts AS (   -- count distinct watchers per repo in 2017
    SELECT
        "repo":"name"::string                                             AS repo_name,
        COUNT(DISTINCT "actor":"login"::string)                           AS watcher_count
    FROM GITHUB_REPOS_DATE.YEAR._2017
    WHERE "type" = 'WatchEvent'
    GROUP BY repo_name
    HAVING watcher_count > 300
),
sample_repos AS (        -- repos that appear in SAMPLE_FILES
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_FILES
)
SELECT
    wc.repo_name,
    wc.watcher_count
FROM watch_counts wc
JOIN sample_repos sr
  ON wc.repo_name = sr."repo_name"
ORDER BY wc.watcher_count DESC
LIMIT 2;
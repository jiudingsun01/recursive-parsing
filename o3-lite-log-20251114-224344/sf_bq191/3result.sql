WITH watch_counts AS (
    /* 1.  Count distinct watchers per repository for 2017 WatchEvents */
    SELECT
        "repo":"name"::string               AS repo_name,
        COUNT(DISTINCT "actor":"login"::string) AS watcher_count
    FROM GITHUB_REPOS_DATE.YEAR."_2017"
    WHERE "type" = 'WatchEvent'
    GROUP BY repo_name
    HAVING COUNT(DISTINCT "actor":"login"::string) > 300
),
ranked_repos AS (
    /* 2.  Rank repositories by watcher count and keep top 2 */
    SELECT
        repo_name,
        watcher_count,
        ROW_NUMBER() OVER (ORDER BY watcher_count DESC) AS rn
    FROM watch_counts
)
SELECT
    sf."repo_name",
    r.watcher_count
FROM ranked_repos r
JOIN GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_FILES sf
      ON sf."repo_name" = r.repo_name
WHERE r.rn <= 2
GROUP BY sf."repo_name", r.watcher_count
ORDER BY r.watcher_count DESC;
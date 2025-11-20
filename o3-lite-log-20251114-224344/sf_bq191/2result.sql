WITH watch_counts AS (
    SELECT
        "repo":"name"::string        AS "repo_name",
        COUNT(DISTINCT "actor":"login"::string) AS "distinct_watchers"
    FROM GITHUB_REPOS_DATE.YEAR."_2017"
    WHERE "type" = 'WatchEvent'
    GROUP BY "repo":"name"::string
    HAVING COUNT(DISTINCT "actor":"login"::string) > 300
)
SELECT
    wc."repo_name",
    wc."distinct_watchers"
FROM watch_counts wc
JOIN (
    SELECT DISTINCT "repo_name"
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_FILES
) sf
  ON wc."repo_name" = sf."repo_name"
ORDER BY
    wc."distinct_watchers" DESC
LIMIT 2;
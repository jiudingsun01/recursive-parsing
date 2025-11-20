WITH python_repos AS (
    SELECT DISTINCT
           "sample_repo_name" AS repo_name
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE LOWER("sample_path") LIKE '%.py'     -- Python files
      AND "size" < 15000                       -- smaller than 15,000 bytes
      AND "content" ILIKE '%def %'             -- contains 'def '
),
watch_events_2017 AS (
    SELECT
        "repo":"name"::string AS repo_name
    FROM GITHUB_REPOS_DATE.YEAR._2017
    WHERE "type" = 'WatchEvent'                -- keep only watch events
)
SELECT
       we.repo_name,
       COUNT(*) AS total_watch_events
FROM watch_events_2017 AS we
JOIN python_repos AS pr
  ON we.repo_name = pr.repo_name               -- only repos with qualifying Python files
GROUP BY we.repo_name
ORDER BY total_watch_events DESC, we.repo_name
LIMIT 3;
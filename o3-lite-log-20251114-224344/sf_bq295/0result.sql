WITH eligible_repos AS (
    /* Repositories that have at least one qualifying Python file */
    SELECT DISTINCT
           "sample_repo_name" AS repo_name
    FROM   GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE  LOWER("sample_path") LIKE '%.py'   -- Python files
      AND  "size" < 15000                     -- smaller than 15 000 bytes
      AND  LOWER("content") LIKE '%def %'     -- contains 'def '
),
watch_events_2017 AS (
    /* Count WatchEvents per repository in 2017 */
    SELECT
           ("repo":"name")::string AS repo_name,
           COUNT(*)               AS watch_event_count
    FROM   GITHUB_REPOS_DATE.YEAR._2017
    WHERE  "type" = 'WatchEvent'
    GROUP  BY 1
)
SELECT
       w.repo_name,
       w.watch_event_count
FROM   watch_events_2017 w
JOIN   eligible_repos e
       ON w.repo_name = e.repo_name
ORDER  BY w.watch_event_count DESC
LIMIT 3;
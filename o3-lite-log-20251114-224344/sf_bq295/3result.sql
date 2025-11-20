WITH python_repos AS (
    -- Repositories that have at least one sampled Python file (<15 000 bytes) containing "def "
    SELECT DISTINCT
           "sample_repo_name" AS "repo_name"
    FROM   GITHUB_REPOS_DATE."GITHUB_REPOS"."SAMPLE_CONTENTS"
    WHERE  LOWER("sample_path") LIKE '%.py'          -- python files
      AND  "size" < 15000                            -- size condition
      AND  "content" ILIKE '%def %'                  -- contains substring "def "
),
watch_events_2017 AS (
    -- Watch events per repository in 2017
    SELECT
           "repo":"name"::string      AS "repo_name",
           COUNT(*)                   AS "watch_events"
    FROM   GITHUB_REPOS_DATE."YEAR"."_2017"
    WHERE  "type" = 'WatchEvent'
    GROUP  BY "repo_name"
)
SELECT
       w."repo_name",
       w."watch_events"
FROM   watch_events_2017 w
JOIN   python_repos p
  ON   w."repo_name" = p."repo_name"
ORDER  BY w."watch_events" DESC
LIMIT  3;
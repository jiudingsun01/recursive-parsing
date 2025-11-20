WITH qualified_repos AS (   -- repositories that have at least one qualifying Python file
    SELECT DISTINCT 
           "sample_repo_name" AS repo_name
    FROM   "GITHUB_REPOS_DATE"."GITHUB_REPOS"."SAMPLE_CONTENTS"
    WHERE  LOWER("sample_path") LIKE '%.py'          -- Python file
      AND  "size" < 15000                           -- smaller than 15 000 bytes
      AND  "content" ILIKE '%def %'                 -- contains substring "def "
), 
watch_counts AS (            -- count WatchEvents per repo in 2017
    SELECT 
        (y."repo":"name"::STRING) AS repo_name,
        COUNT(*)                 AS watch_events
    FROM   "GITHUB_REPOS_DATE"."YEAR"."_2017" y
    WHERE  y."type" = 'WatchEvent'
      AND  y."repo" IS NOT NULL
    GROUP  BY (y."repo":"name"::STRING)
)
SELECT 
    wc.repo_name,
    wc.watch_events
FROM   watch_counts      wc
JOIN   qualified_repos   qr
       ON wc.repo_name = qr.repo_name
ORDER BY 
       wc.watch_events DESC
LIMIT 3;
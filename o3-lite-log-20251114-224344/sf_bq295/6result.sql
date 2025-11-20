WITH python_repos AS (
    SELECT DISTINCT LOWER(sf."repo_name") AS "repo_name"
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_FILES  sf
    JOIN GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_CONTENTS sc
          ON sf."id" = sc."id"
    WHERE LOWER(sf."path") LIKE '%.py'            -- python files
      AND sc."binary" = FALSE                     -- text files only
      AND sc."size" < 15000                       -- size < 15,000 bytes
      AND sc."content" ILIKE '%def %'             -- contains the substring "def "
),
watch_counts AS (
    SELECT 
        LOWER(CAST("repo":"name" AS STRING)) AS "repo_name",
        COUNT(*)                                AS "watch_events"
    FROM GITHUB_REPOS_DATE.YEAR._2017
    WHERE "type" = 'WatchEvent'
    GROUP BY LOWER(CAST("repo":"name" AS STRING))
)
SELECT 
    wc."repo_name"       AS "repository",
    wc."watch_events"    AS "total_watch_events_2017"
FROM watch_counts wc
JOIN python_repos pr
  ON wc."repo_name" = pr."repo_name"
ORDER BY wc."watch_events" DESC
LIMIT 3;
WITH py_repos AS (
    /* Repositories having at least one qualifying Python file */
    SELECT DISTINCT LOWER(sf."repo_name") AS repo_name
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS."SAMPLE_FILES"     sf
    JOIN GITHUB_REPOS_DATE.GITHUB_REPOS."SAMPLE_CONTENTS"  sc
          ON sc."id" = sf."id"
    WHERE LOWER(sf."path") LIKE '%.py'          -- Python files
      AND sc."size" < 15000                     -- < 15 000 bytes
      AND sc."binary" = FALSE                  -- text files
      AND sc."content" ILIKE '%def %'           -- contains "def "
),
watch_counts AS (
    /* Count WatchEvents per repo in 2017 */
    SELECT
        LOWER("repo":"name"::string) AS repo_name,
        COUNT(*)                     AS watch_events
    FROM GITHUB_REPOS_DATE.YEAR."_2017"
    WHERE "type" = 'WatchEvent'
    GROUP BY LOWER("repo":"name"::string)
)
SELECT 
    w.repo_name,
    w.watch_events
FROM watch_counts w
JOIN py_repos p
  ON w.repo_name = p.repo_name
ORDER BY w.watch_events DESC
LIMIT 3;
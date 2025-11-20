WITH "python_repos" AS (
    SELECT DISTINCT "sample_repo_name" AS "repo_name"
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE LOWER("sample_path") LIKE '%.py'          -- Python files
      AND "binary" = FALSE                          -- ensure text files
      AND "size" < 15000                            -- smaller than 15 000 bytes
      AND "content" ILIKE '%def %'                  -- contains substring "def "
), "watch_events_2017" AS (
    SELECT
        "repo":"name"::string AS "repo_name"
    FROM GITHUB_REPOS_DATE.YEAR._2017
    WHERE "type" = 'WatchEvent'                     -- only watch events
)
SELECT
    w."repo_name",
    COUNT(*) AS "watch_event_count"
FROM "watch_events_2017" AS w
JOIN "python_repos" AS p
  ON w."repo_name" = p."repo_name"                  -- keep repos with qualifying Python files
GROUP BY w."repo_name"
ORDER BY "watch_event_count" DESC
LIMIT 3;
WITH valid_repos AS (
    /* Repositories that have at least one Python (.py) file
       smaller than 15 000 bytes whose content contains 'def ' */
    SELECT DISTINCT
           "sample_repo_name"      AS repo_name
    FROM   GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE  LOWER("sample_path") LIKE '%.py'          -- Python files
      AND  "size" < 15000                            -- smaller than 15 000 bytes
      AND  "binary" = FALSE                          -- ignore binaries
      AND  "content" ILIKE '%def %'                  -- contains the substring 'def '
),
watch_counts AS (
    /* Count WatchEvents per repository in 2017 */
    SELECT
        "repo":"name"::string  AS repo_name,
        COUNT(*)               AS total_watch_events
    FROM   GITHUB_REPOS_DATE.YEAR."_2017"
    WHERE  "type" = 'WatchEvent'
    GROUP  BY "repo":"name"::string
)
SELECT
       w.repo_name,
       w.total_watch_events
FROM   watch_counts w
JOIN   valid_repos v
  ON   w.repo_name = v.repo_name
ORDER BY
         w.total_watch_events DESC
LIMIT 3;
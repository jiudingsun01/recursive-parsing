WITH april_2022_events AS (   /* events for April 2022 */
    SELECT
        ("repo":"name")::string  AS "REPO_NAME",
        "type"                   AS "EVENT_TYPE"
    FROM GITHUB_REPOS_DATE.MONTH."_202204"
),
repo_event_counts AS (        /* aggregate activity counts per repo */
    SELECT
        "REPO_NAME",
        COUNT_IF("EVENT_TYPE" = 'WatchEvent')                                   AS "WATCH_EVENTS",
        COUNT_IF("EVENT_TYPE" IN ('IssuesEvent', 'IssueCommentEvent'))          AS "ISSUE_EVENTS",
        COUNT_IF("EVENT_TYPE" = 'ForkEvent')                                    AS "FORK_EVENTS"
    FROM april_2022_events
    GROUP BY "REPO_NAME"
),
licensed_repos AS (           /* repositories with approved licenses */
    SELECT
        "repo_name"        AS "REPO_NAME"
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.LICENSES
    WHERE LOWER("license") IN ('artistic-2.0', 'isc', 'mit', 'apache-2.0')
),
python_master_repos AS (      /* repos having at least one .py file on master */
    SELECT DISTINCT
        "repo_name"        AS "REPO_NAME"
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_FILES
    WHERE "ref" = 'refs/heads/master'
      AND LOWER("path") LIKE '%.py'
),
eligible_repos AS (           /* repos satisfying both license & python criteria */
    SELECT DISTINCT
        l."REPO_NAME"
    FROM licensed_repos       AS l
    JOIN python_master_repos  AS p
      ON l."REPO_NAME" = p."REPO_NAME"
)
SELECT
    r."REPO_NAME",
    (r."FORK_EVENTS" + r."ISSUE_EVENTS" + r."WATCH_EVENTS") AS "ACTIVITY_SCORE",
    r."FORK_EVENTS",
    r."ISSUE_EVENTS",
    r."WATCH_EVENTS"
FROM repo_event_counts AS r
JOIN eligible_repos    AS e
  ON r."REPO_NAME" = e."REPO_NAME"
ORDER BY "ACTIVITY_SCORE" DESC
LIMIT 1;
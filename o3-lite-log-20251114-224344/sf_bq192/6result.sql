WITH april22_events AS (
    /* 1. all events from April 2022 */
    SELECT
        PARSE_JSON("repo"):"name"::STRING        AS REPO_NAME,
        "type"                                   AS EVENT_TYPE,
        PARSE_JSON("actor"):"login"::STRING      AS ACTOR_LOGIN
    FROM GITHUB_REPOS_DATE.MONTH._202204
),

/* 2. distinct watchers per repo */
watchers AS (
    SELECT
        REPO_NAME,
        COUNT(DISTINCT ACTOR_LOGIN) AS WATCH_CNT
    FROM april22_events
    WHERE EVENT_TYPE = 'WatchEvent'
    GROUP BY REPO_NAME
),

/* 3. issue-related events per repo */
issues AS (
    SELECT
        REPO_NAME,
        COUNT(*) AS ISSUE_CNT
    FROM april22_events
    WHERE EVENT_TYPE IN ('IssuesEvent', 'IssueCommentEvent')
    GROUP BY REPO_NAME
),

/* 4. fork events per repo */
forks AS (
    SELECT
        REPO_NAME,
        COUNT(*) AS FORK_CNT
    FROM april22_events
    WHERE EVENT_TYPE = 'ForkEvent'
    GROUP BY REPO_NAME
),

/* 5. repos that contain at least one .py file on master */
python_repos AS (
    SELECT DISTINCT
        "repo_name" AS REPO_NAME
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_FILES
    WHERE "ref" = 'refs/heads/master'
      AND LOWER("path") LIKE '%.py'
),

/* 6. repos with an accepted open-source license */
licensed_repos AS (
    SELECT
        "repo_name" AS REPO_NAME
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.LICENSES
    WHERE LOWER("license") IN ('artistic-2.0', 'isc', 'mit', 'apache-2.0')
),

/* 7. combine activity counts */
activity AS (
    SELECT
        COALESCE(t1.REPO_NAME, f.REPO_NAME)                 AS REPO_NAME,
        COALESCE(t1.WATCH_CNT, 0)                           AS WATCH_CNT,
        COALESCE(t1.ISSUE_CNT, 0)                           AS ISSUE_CNT,
        COALESCE(f.FORK_CNT, 0)                             AS FORK_CNT
    FROM (
        SELECT
            COALESCE(w.REPO_NAME, i.REPO_NAME)              AS REPO_NAME,
            COALESCE(w.WATCH_CNT, 0)                        AS WATCH_CNT,
            COALESCE(i.ISSUE_CNT, 0)                        AS ISSUE_CNT
        FROM watchers w
        FULL OUTER JOIN issues i
              ON w.REPO_NAME = i.REPO_NAME
    ) t1
    FULL OUTER JOIN forks f
          ON t1.REPO_NAME = f.REPO_NAME
),

/* 8. apply license and python-file filters and compute activity score */
filtered AS (
    SELECT
        a.REPO_NAME,
        a.WATCH_CNT,
        a.ISSUE_CNT,
        a.FORK_CNT,
        (a.WATCH_CNT + a.ISSUE_CNT + a.FORK_CNT) AS ACTIVITY_SCORE
    FROM activity a
    JOIN python_repos  p ON a.REPO_NAME = p.REPO_NAME
    JOIN licensed_repos l ON a.REPO_NAME = l.REPO_NAME
)

/* 9. most active repo */
SELECT
    REPO_NAME,
    ACTIVITY_SCORE
FROM filtered
ORDER BY ACTIVITY_SCORE DESC
LIMIT 1;
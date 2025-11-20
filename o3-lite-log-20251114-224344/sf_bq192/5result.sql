WITH april_events AS (
    /* Events from April 2022 */
    SELECT
        PARSE_JSON("repo"):"name"::STRING          AS REPO_NAME,
        "type"                                     AS EVENT_TYPE,
        PARSE_JSON("actor"):"login"::STRING        AS ACTOR_LOGIN
    FROM GITHUB_REPOS_DATE.MONTH."_202204"
),
activity AS (
    /* Count forks, issues, and distinct watchers per repository */
    SELECT
        REPO_NAME,
        SUM(CASE WHEN EVENT_TYPE = 'ForkEvent'   THEN 1 ELSE 0 END)                      AS FORKS,
        SUM(CASE WHEN EVENT_TYPE = 'IssuesEvent' THEN 1 ELSE 0 END)                      AS ISSUES,
        COUNT(DISTINCT CASE WHEN EVENT_TYPE = 'WatchEvent' THEN ACTOR_LOGIN END)         AS WATCHES
    FROM april_events
    WHERE EVENT_TYPE IN ('ForkEvent', 'IssuesEvent', 'WatchEvent')
    GROUP BY REPO_NAME
),
python_repos AS (
    /* Repositories with at least one .py file on master branch */
    SELECT DISTINCT
        "repo_name" AS REPO_NAME
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_FILES
    WHERE "ref" = 'refs/heads/master'
      AND LOWER("path") LIKE '%.py'
),
licensed_repos AS (
    /* Repositories with an allowed license */
    SELECT
        "repo_name" AS REPO_NAME
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.LICENSES
    WHERE LOWER("license") IN ('artistic-2.0', 'isc', 'mit', 'apache-2.0')
),
combined AS (
    SELECT
        a.REPO_NAME,
        a.FORKS,
        a.ISSUES,
        a.WATCHES,
        (a.FORKS + a.ISSUES + a.WATCHES) AS ACTIVITY_SCORE
    FROM activity a
    JOIN python_repos  p ON a.REPO_NAME = p.REPO_NAME
    JOIN licensed_repos l ON a.REPO_NAME = l.REPO_NAME
)
SELECT
    REPO_NAME,
    ACTIVITY_SCORE
FROM combined
ORDER BY ACTIVITY_SCORE DESC
LIMIT 1;
WITH js_repos AS (
    /* Repositories that list JavaScript among their languages */
    SELECT DISTINCT
           "repo_name"
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.LANGUAGES
    WHERE LOWER(CAST("language" AS STRING)) LIKE '%javascript%'
),
pr_creation_events AS (
    /* Pull-request creation (“opened”) events on 2023-01-18 */
    SELECT
           ("repo":"name")::string             AS repo_name,
           (PARSE_JSON("payload"):"action")::string AS action
    FROM GITHUB_REPOS_DATE.DAY."_20230118"
    WHERE "type" = 'PullRequestEvent'
)

SELECT
       COUNT(*) AS "pull_request_creation_events"
FROM   pr_creation_events AS e
JOIN   js_repos           AS l
  ON   UPPER(e.repo_name) = UPPER(l."repo_name")
WHERE  e.action = 'opened';
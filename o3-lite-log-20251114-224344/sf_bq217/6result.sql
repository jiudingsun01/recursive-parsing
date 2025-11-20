WITH pr_events AS (
    /* Pull-request creation (“opened”) events on 2023-01-18 */
    SELECT
        "repo":"name"::string AS repo_name
    FROM GITHUB_REPOS_DATE.DAY."_20230118"
    WHERE "type" = 'PullRequestEvent'
      AND TRY_PARSE_JSON("payload"):action::string = 'opened'
),
js_repos AS (
    /* Repositories that list JavaScript among their languages */
    SELECT
        "repo_name" AS repo_name
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.LANGUAGES
    WHERE POSITION('javascript', LOWER(TO_VARCHAR("language"))) > 0
)
SELECT
    COUNT(*) AS pull_request_creation_events
FROM pr_events p
JOIN js_repos j
  ON p.repo_name = j.repo_name;
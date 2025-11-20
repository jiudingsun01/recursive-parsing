WITH pr_events AS (
    -- Pull request creation events on 2023-01-18
    SELECT
        d."repo":"name"::string        AS "repo_name"
    FROM GITHUB_REPOS_DATE.DAY."_20230118" AS d
    WHERE d."type" = 'PullRequestEvent'
      AND LOWER(TRY_PARSE_JSON(d."payload"):"action"::string) = 'opened'
)

SELECT COUNT(*) AS "pull_request_creation_events"
FROM pr_events AS e
JOIN GITHUB_REPOS_DATE.GITHUB_REPOS."LANGUAGES" AS l
  ON l."repo_name" = e."repo_name"
WHERE l."language":"JavaScript" IS NOT NULL;
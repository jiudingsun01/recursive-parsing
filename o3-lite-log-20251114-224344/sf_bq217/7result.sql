WITH pr_events AS (
    SELECT
        (e."repo":"name")::string AS "repo_name"
    FROM GITHUB_REPOS_DATE.DAY."_20230118" e
    WHERE e."type" = 'PullRequestEvent'
      AND LOWER( (PARSE_JSON(e."payload"):action)::string ) = 'opened'   -- only PR creations
)
SELECT COUNT(*) AS "pull_request_creation_events"
FROM pr_events AS pe
JOIN GITHUB_REPOS_DATE.GITHUB_REPOS.LANGUAGES AS l
  ON l."repo_name" = pe."repo_name"
WHERE l."language":"JavaScript" IS NOT NULL;   -- repositories that include JavaScript
SELECT COUNT(*) AS "pull_request_creation_events"
FROM GITHUB_REPOS_DATE.DAY."_20230118" AS e
JOIN GITHUB_REPOS_DATE.GITHUB_REPOS.LANGUAGES AS l
  ON LOWER(TO_VARCHAR(e."repo":"name")) = LOWER(l."repo_name")
WHERE e."type" = 'PullRequestEvent'
  AND e."payload" LIKE '%"action":"opened"%'
  AND l."language"::string ILIKE '%JavaScript%'
;
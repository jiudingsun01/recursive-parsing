SELECT 
    COUNT(*) AS "PULL_REQUEST_CREATIONS"
FROM 
    GITHUB_REPOS_DATE.DAY."_20230118"        AS e
JOIN 
    GITHUB_REPOS_DATE.GITHUB_REPOS."LANGUAGES" AS l
      ON e."repo":"name"::string = l."repo_name"
WHERE 
    e."type" = 'PullRequestEvent'
    AND LOWER( (PARSE_JSON(e."payload"):"action")::string ) = 'opened'
    AND l."language":"JavaScript" IS NOT NULL;
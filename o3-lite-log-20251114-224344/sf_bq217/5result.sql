SELECT
    COUNT(*) AS "PULL_REQUEST_CREATIONS_JS"
FROM
    GITHUB_REPOS_DATE.DAY."_20230118" AS e
JOIN
    GITHUB_REPOS_DATE.GITHUB_REPOS."LANGUAGES" AS l
      ON l."repo_name" = e."repo":name::string
WHERE
    e."type" = 'PullRequestEvent'                                   -- retain only pull request events
    AND PARSE_JSON(e."payload"):action::string = 'opened'           -- keep only creation (opened) actions
    AND l."language"::string ILIKE '%JavaScript%'                   -- repositories that list JavaScript among languages
;
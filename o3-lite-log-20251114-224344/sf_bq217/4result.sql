SELECT
    COUNT(*) AS "pull_request_opened_event_count"
FROM
    GITHUB_REPOS_DATE.DAY."_20230118" AS d
JOIN
    GITHUB_REPOS_DATE.GITHUB_REPOS.LANGUAGES AS l
    ON LOWER(d."repo":"name"::string) = LOWER(l."repo_name")
WHERE
    d."type" = 'PullRequestEvent'
    AND PARSE_JSON(d."payload"):"action"::string = 'opened'         -- pull-request creation
    AND l."language":"JavaScript" IS NOT NULL                        -- repo has JavaScript among its languages
;
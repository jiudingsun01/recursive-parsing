WITH pull_events AS (  -- PullRequestEvents on 2023-01-18
    SELECT
        "repo":"name"::STRING AS repo_name
    FROM GITHUB_REPOS_DATE.DAY."_20230118"
    WHERE "type" = 'PullRequestEvent'
), primary_languages AS (  -- language entry with the highest "bytes" per repo
    SELECT
        l."repo_name",
        fl.value:"name"::STRING   AS language,
        ROW_NUMBER() OVER (
            PARTITION BY l."repo_name"
            ORDER BY fl.value:"bytes"::NUMBER DESC
        ) AS rn
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.LANGUAGES l,
         LATERAL FLATTEN(input => l."language") fl
), repo_primary_language AS (  -- retain only primary language rows
    SELECT
        "repo_name",
        language
    FROM primary_languages
    WHERE rn = 1
)
SELECT
    rl.language AS "PRIMARY_LANGUAGE"
FROM
    pull_events pe
JOIN
    repo_primary_language rl
  ON pe.repo_name = rl."repo_name"
GROUP BY
    rl.language
HAVING
    COUNT(*) >= 5;
WITH PULL_REQUEST_EVENTS AS (   -- all PullRequestEvents on 2023-01-18
    SELECT
        e."repo":"name"::string AS REPO_NAME
    FROM "GITHUB_REPOS_DATE"."DAY"."_20230118" AS e
    WHERE e."type" = 'PullRequestEvent'
),
PRIMARY_LANGUAGES AS (          -- primary language (largest byte count) for each repo
    SELECT
        t.REPO_NAME,
        t.LANGUAGE,
        ROW_NUMBER() OVER (PARTITION BY t.REPO_NAME ORDER BY t.BYTES DESC) AS RN
    FROM (
        SELECT
            l."repo_name"                                    AS REPO_NAME,
            f.value:"name"::string                           AS LANGUAGE,
            f.value:"bytes"::number                          AS BYTES
        FROM "GITHUB_REPOS_DATE"."GITHUB_REPOS"."LANGUAGES"  AS l,
             LATERAL FLATTEN(input => l."language")          AS f
        WHERE f.value:"name" IS NOT NULL
      ) AS t
)
SELECT
    pl.LANGUAGE          AS PRIMARY_LANGUAGE,
    COUNT(*)             AS PULLREQUESTEVENT_COUNT
FROM PULL_REQUEST_EVENTS AS pe
JOIN PRIMARY_LANGUAGES   AS pl
  ON pe.REPO_NAME = pl.REPO_NAME
WHERE pl.RN = 1                    -- keep only the primary language per repo
GROUP BY pl.LANGUAGE
HAVING COUNT(*) >= 5               -- at least 5 PullRequestEvents
ORDER BY PRIMARY_LANGUAGE;
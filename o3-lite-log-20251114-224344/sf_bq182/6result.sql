WITH primary_languages_raw AS (  -- extract each repo's languages with their byte counts
    SELECT
        l."repo_name",
        CASE
            WHEN TYPEOF(f.value) = 'OBJECT'
                 THEN f.value:"name"::STRING               -- array of {"name":..,"bytes":..}
            ELSE f.key::STRING                             -- map of "language" : bytes
        END                         AS "language",
        CASE
            WHEN TYPEOF(f.value) = 'OBJECT'
                 THEN f.value:"bytes"::NUMBER
            ELSE f.value::NUMBER
        END                         AS "bytes"
    FROM "GITHUB_REPOS_DATE"."GITHUB_REPOS"."LANGUAGES" AS l
         , LATERAL FLATTEN(input => l."language") AS f
    WHERE (
            TYPEOF(f.value) = 'OBJECT'  AND f.value:"name"  IS NOT NULL
          ) OR (
            TYPEOF(f.value) <> 'OBJECT' AND f.key IS NOT NULL
          )
),
primary_languages AS (          -- keep only the largest-byte language per repo
    SELECT
        "repo_name",
        "language"
    FROM (
        SELECT
            prl."repo_name",
            prl."language",
            prl."bytes",
            ROW_NUMBER() OVER (PARTITION BY prl."repo_name" ORDER BY prl."bytes" DESC) AS rn
        FROM primary_languages_raw AS prl
    )
    WHERE rn = 1                -- primary language per repo
),
pull_request_events AS (        -- pull-request events on 2023-01-18
    SELECT
        (d."repo":"name")::STRING AS "repo_name"
    FROM "GITHUB_REPOS_DATE"."DAY"."_20230118" AS d
    WHERE d."type" = 'PullRequestEvent'
)
SELECT
    pl."language",
    COUNT(*) AS "pull_request_event_count"
FROM pull_request_events AS pr
JOIN primary_languages AS pl
  ON pr."repo_name" = pl."repo_name"
GROUP BY pl."language"
HAVING COUNT(*) >= 5
ORDER BY "pull_request_event_count" DESC;
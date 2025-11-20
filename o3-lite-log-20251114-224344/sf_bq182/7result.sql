WITH pull_request_events AS (
    -- PullRequestEvents on 2023-01-18
    SELECT
        (d."repo":"name")::STRING AS repo_name
    FROM "GITHUB_REPOS_DATE"."DAY"."_20230118" AS d
    WHERE d."type" = 'PullRequestEvent'
      AND TO_DATE(TO_TIMESTAMP_TZ(d."created_at" / 1000000)) = '2023-01-18'
), repo_language_bytes AS (
    -- Expand each repo's language list and capture bytes per language
    SELECT
        rl."repo_name"::STRING                     AS repo_name,
        (l.value:"name")::STRING                  AS language,
        (l.value:"bytes")::NUMBER                 AS bytes,
        ROW_NUMBER() OVER (PARTITION BY rl."repo_name"
                           ORDER BY (l.value:"bytes")::NUMBER DESC) AS rn
    FROM "GITHUB_REPOS_DATE"."GITHUB_REPOS"."LANGUAGES" rl,
         LATERAL FLATTEN (INPUT => rl."language") l
), repo_primary_language AS (
    -- Select the primary (largest-byte) language per repo
    SELECT
        repo_name,
        language
    FROM repo_language_bytes
    WHERE rn = 1
)
SELECT
    rpl.language
FROM pull_request_events       AS pre
JOIN repo_primary_language     AS rpl
  ON pre.repo_name = rpl.repo_name
GROUP BY rpl.language
HAVING COUNT(*) >= 5;
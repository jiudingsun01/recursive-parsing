WITH pr_events AS (      /* PullRequestEvents on 2023-01-18 */
    SELECT
        t."repo":"name"::string AS repo_name
    FROM
        GITHUB_REPOS_DATE.DAY."_20230118"  AS t
    WHERE
        t."type" = 'PullRequestEvent'
),
primary_lang AS (        /* primary (largest-bytes) language per repo */
    SELECT
        l."repo_name",
        (f.value:"name")::string  AS language,
        ROW_NUMBER() OVER (
            PARTITION BY l."repo_name"
            ORDER BY (f.value:"bytes")::NUMBER DESC
        ) AS rn
    FROM
        GITHUB_REPOS_DATE.GITHUB_REPOS.LANGUAGES AS l,
        LATERAL FLATTEN(input => l."language") AS f
),
repo_primary AS (        /* keep only primary language rows */
    SELECT
        "repo_name",
        language
    FROM
        primary_lang
    WHERE
        rn = 1
),
pr_by_language AS (      /* count PR events per language */
    SELECT
        rp.language          AS programming_language,
        COUNT(*)             AS pr_event_count
    FROM
        pr_events   AS pe
        JOIN repo_primary rp
          ON pe.repo_name = rp."repo_name"
    GROUP BY
        rp.language
)
SELECT
    programming_language AS "PROGRAMMING_LANGUAGE",
    pr_event_count       AS "PULL_REQUEST_EVENT_COUNT"
FROM
    pr_by_language
WHERE
    pr_event_count >= 5
ORDER BY
    pr_event_count DESC,
    programming_language;
WITH pull_requests AS (
    /* PullRequestEvent rows on 2023-01-18 */
    SELECT
        "repo":"name"::string AS repo_name
    FROM GITHUB_REPOS_DATE.DAY."_20230118"
    WHERE "type" = 'PullRequestEvent'
),
primary_languages AS (
    /* Determine each repo's primary language (largest byte count) */
    SELECT
        l."repo_name",
        f.value:"name"::string                      AS language,
        ROW_NUMBER() OVER (
            PARTITION BY l."repo_name"
            ORDER BY f.value:"bytes"::number DESC
        )                                           AS rn
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS."LANGUAGES" AS l,
         LATERAL FLATTEN(input => l."language")     AS f
),
repo_primary_lang AS (
    /* Keep only the top-byte language for each repo */
    SELECT
        "repo_name",
        language
    FROM primary_languages
    WHERE rn = 1
)
SELECT
    rpl.language                    AS PRIMARY_LANGUAGE,
    COUNT(*)                        AS PULLREQUESTEVENT_COUNT
FROM pull_requests  pr
JOIN repo_primary_lang rpl
  ON pr.repo_name = rpl."repo_name"
GROUP BY
    rpl.language
HAVING
    COUNT(*) >= 5
ORDER BY
    PRIMARY_LANGUAGE;
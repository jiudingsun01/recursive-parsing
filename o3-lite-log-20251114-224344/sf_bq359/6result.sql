WITH expanded_languages AS (
    /* Expand each JSON element in the "language" column */
    SELECT
        l."repo_name",
        f.value:"name"::STRING                                   AS "language_name",
        TRY_TO_NUMBER(f.value:"bytes"::STRING)                  AS "bytes"
    FROM GITHUB_REPOS.GITHUB_REPOS."LANGUAGES" l,
         LATERAL FLATTEN(INPUT => l."language") f
),
primary_language_per_repo AS (
    /* Keep only the primary (largest-byte) language for every repo */
    SELECT
        "repo_name",
        "language_name",
        ROW_NUMBER() OVER (
            PARTITION BY "repo_name"
            ORDER BY "bytes" DESC NULLS LAST
        ) AS "rn"
    FROM expanded_languages
),
javascript_primary_repos AS (
    /* Repositories whose primary language is JavaScript */
    SELECT "repo_name"
    FROM primary_language_per_repo
    WHERE "rn" = 1
      AND UPPER("language_name") = 'JAVASCRIPT'
),
commit_counts AS (
    /* Count commits for those repositories */
    SELECT
        sc."repo_name",
        COUNT(*) AS "commit_count"
    FROM GITHUB_REPOS.GITHUB_REPOS."SAMPLE_COMMITS" sc
    JOIN javascript_primary_repos jpr
      ON sc."repo_name" = jpr."repo_name"
    GROUP BY sc."repo_name"
)
SELECT
    "repo_name",
    "commit_count"
FROM commit_counts
ORDER BY "commit_count" DESC
LIMIT 2;
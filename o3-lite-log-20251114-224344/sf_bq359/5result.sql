WITH LANG_DETAILS AS (
    /* Extract each language entry (`name`, `bytes`) from the JSON array */
    SELECT
        "repo_name",
        f.value:"name"::string   AS language,
        COALESCE(f.value:"bytes"::number, 0) AS bytes
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
         , LATERAL FLATTEN(input => "language") f
),
PRIMARY_LANG AS (
    /* Keep the language with the highest byte count for each repo */
    SELECT
        "repo_name",
        language,
        ROW_NUMBER() OVER (PARTITION BY "repo_name" ORDER BY bytes DESC) AS rn
    FROM LANG_DETAILS
),
JS_PRIMARY_REPOS AS (
    /* Repositories whose primary language is JavaScript */
    SELECT "repo_name"
    FROM PRIMARY_LANG
    WHERE rn = 1
      AND UPPER(language) = 'JAVASCRIPT'
),
COMMIT_COUNTS AS (
    /* Count commits per repository */
    SELECT
        "repo_name",
        COUNT(*) AS commit_count
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS
    GROUP BY "repo_name"
)
SELECT
    c."repo_name",
    c.commit_count
FROM COMMIT_COUNTS c
JOIN JS_PRIMARY_REPOS j
  ON c."repo_name" = j."repo_name"
ORDER BY c.commit_count DESC
LIMIT 2;
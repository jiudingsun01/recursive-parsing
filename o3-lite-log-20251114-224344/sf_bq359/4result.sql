WITH lang_flat AS (
    /* Explode the language JSON into (repo, language, bytes) rows
       handling both of GitHub’s formats:
       1)  { "JavaScript": 12345, "Python": 678 }
       2)  [ { "name": "JavaScript", "bytes": 12345 }, ... ]                */
    SELECT
        l."repo_name",
        /* language name */
        CASE
            WHEN TYPEOF(f.value) = 'OBJECT'            THEN f.value:"name"::STRING         -- array-of-objects form
            ELSE f.key::STRING                                                              -- simple object form
        END                                                                     AS "language_name",
        /* byte count */
        CASE
            WHEN TYPEOF(f.value) = 'OBJECT'            THEN f.value:"bytes"::NUMBER        -- array-of-objects form
            WHEN TYPEOF(f.value) = 'NUMBER'            THEN f.value::NUMBER                -- simple object form
            ELSE NULL
        END                                                                     AS "bytes"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES l,
         LATERAL FLATTEN(input => l."language") f
    WHERE
        /* discard rows where we could not determine bytes */
        (TYPEOF(f.value) = 'OBJECT' AND f.value:"bytes" IS NOT NULL)
        OR TYPEOF(f.value) = 'NUMBER'
), primary_language AS (
    /* For each repo keep only the language with the most bytes */
    SELECT
        "repo_name",
        "language_name",
        ROW_NUMBER() OVER (PARTITION BY "repo_name" ORDER BY "bytes" DESC) AS rn
    FROM lang_flat
), javascript_repos AS (
    /* Repositories whose primary language is JavaScript */
    SELECT "repo_name"
    FROM primary_language
    WHERE rn = 1
      AND UPPER("language_name") = 'JAVASCRIPT'
)
SELECT
    c."repo_name",
    COUNT(*) AS "commit_count"
FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS c
JOIN javascript_repos j
  ON c."repo_name" = j."repo_name"
GROUP BY c."repo_name"
ORDER BY "commit_count" DESC
LIMIT 2;
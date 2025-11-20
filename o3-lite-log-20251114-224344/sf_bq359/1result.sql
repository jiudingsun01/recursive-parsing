WITH exploded_languages AS (
    -- Turn each VARIANT "language" column into rows (repo_name, language, bytes)
    SELECT
        l."repo_name",
        -- Determine language name depending on VARIANT structure
        CASE
            WHEN TYPEOF(f.value) = 'OBJECT' THEN f.value:"name"::string         -- array element: {"name": "...", "bytes": ...}
            ELSE f.key::string                                                  -- object element: "JavaScript": 12345
        END                                                          AS "language",
        CASE
            WHEN TYPEOF(f.value) = 'OBJECT' THEN f.value:"bytes"::number        -- bytes from object element
            ELSE f.value::number                                                -- bytes from scalar value
        END                                                          AS "bytes"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES l,
         LATERAL FLATTEN(input => l."language") f
), primary_languages AS (
    -- For each repo, keep the language with the highest byte count
    SELECT
        "repo_name",
        "language",
        ROW_NUMBER() OVER (PARTITION BY "repo_name" ORDER BY "bytes" DESC) AS "rn"
    FROM exploded_languages
), repos_with_js_primary AS (
    -- Repos where the primary language is JavaScript
    SELECT "repo_name"
    FROM primary_languages
    WHERE "rn" = 1
      AND UPPER("language") = 'JAVASCRIPT'
), commit_totals AS (
    -- Count commits per repository
    SELECT
        "repo_name",
        COUNT(*) AS "commit_count"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS
    GROUP BY "repo_name"
)
-- Final selection: top two JavaScript repos by commit count
SELECT
    ct."repo_name",
    ct."commit_count"
FROM commit_totals ct
JOIN repos_with_js_primary r
  ON ct."repo_name" = r."repo_name"
ORDER BY
    ct."commit_count" DESC
LIMIT 2;
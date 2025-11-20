WITH lang_exp AS (
    SELECT
        "repo_name",
        CASE 
            WHEN TYPEOF(f.value) = 'OBJECT' 
                 THEN f.value:"name"::STRING 
                 ELSE f.key::STRING 
        END                                              AS "language",
        CASE 
            WHEN TYPEOF(f.value) = 'OBJECT' 
                 THEN f.value:"bytes"::NUMBER 
                 ELSE f.value::NUMBER 
        END                                              AS "bytes"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES,
         LATERAL FLATTEN(input => "language") AS f
), primary_lang AS (
    SELECT
        "repo_name",
        "language",
        "bytes",
        ROW_NUMBER() OVER (PARTITION BY "repo_name" ORDER BY "bytes" DESC) AS "rn"
    FROM lang_exp
), js_repos AS (
    SELECT "repo_name"
    FROM primary_lang
    WHERE "rn" = 1
      AND "language" ILIKE 'JavaScript'
), commit_counts AS (
    SELECT
        "repo_name",
        COUNT(*) AS "commit_count"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS
    GROUP BY "repo_name"
)
SELECT
    cc."repo_name",
    cc."commit_count"
FROM commit_counts cc
JOIN js_repos jr
  ON cc."repo_name" = jr."repo_name"
ORDER BY cc."commit_count" DESC
LIMIT 2;
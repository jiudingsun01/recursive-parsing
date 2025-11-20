WITH shell_repos AS (
    SELECT
        l."repo_name"
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES l
    -- keep repos whose language data shows usage of Shell
    WHERE (
        (l."language":"Shell" IS NOT NULL AND l."language":"Shell"::FLOAT > 0)
        OR (CAST(l."language" AS STRING) ILIKE '%Shell%')
    )
),
shell_apache_repos AS (
    SELECT DISTINCT
        sr."repo_name"
    FROM shell_repos sr
    JOIN GITHUB_REPOS.GITHUB_REPOS.LICENSES lic
      ON sr."repo_name" = lic."repo_name"
    WHERE LOWER(lic."license") = 'apache-2.0'
)
SELECT
    COUNT(*) AS "commit_count"
FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS c
JOIN shell_apache_repos r
  ON c."repo_name" = r."repo_name"
WHERE LENGTH(c."message") > 5
  AND LENGTH(c."message") < 10000
  AND NOT REGEXP_LIKE(LOWER(LTRIM(c."message")), '^(merge|update|test)\b')
;
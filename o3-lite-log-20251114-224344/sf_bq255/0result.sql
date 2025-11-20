WITH repos_shell_apache AS (
    /* repositories that both have Apache-2.0 licence and list Shell among their languages */
    SELECT lic."repo_name"
    FROM   GITHUB_REPOS.GITHUB_REPOS.LICENSES  lic
    WHERE  LOWER(lic."license") = 'apache-2.0'
    INTERSECT
    SELECT lang."repo_name"
    FROM   GITHUB_REPOS.GITHUB_REPOS.LANGUAGES lang,
           LATERAL FLATTEN(input => lang."language") f
    WHERE  LOWER(f.key::string) = 'shell'
)
SELECT COUNT(*) AS "commit_message_count"
FROM   GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS c
WHERE  c."repo_name" IN (SELECT "repo_name" FROM repos_shell_apache)
  AND  c."message" IS NOT NULL
  AND  LENGTH(c."message") BETWEEN 6 AND 9999
  AND  NOT REGEXP_LIKE(c."message", '^(merge|update|test)', 'i');
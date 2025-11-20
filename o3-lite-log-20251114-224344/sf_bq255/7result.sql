SELECT COUNT(*) AS "commit_message_count"
FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS AS sc
JOIN (
      /* repositories that include Shell in their language list */
      SELECT DISTINCT "repo_name"
      FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES
      WHERE CAST("language" AS STRING) ILIKE '%Shell%'
     ) AS shell_repos
     ON sc."repo_name" = shell_repos."repo_name"
JOIN GITHUB_REPOS.GITHUB_REPOS.LICENSES AS lic
     ON sc."repo_name" = lic."repo_name"
        AND LOWER(lic."license") = 'apache-2.0'
WHERE LENGTH(sc."message") > 5
  AND LENGTH(sc."message") < 10000
  /* exclude messages that start with merge, update or test (case-insensitive) */
  AND NOT (
           LOWER(TRIM(sc."message")) LIKE 'merge%'
        OR LOWER(TRIM(sc."message")) LIKE 'update%'
        OR LOWER(TRIM(sc."message")) LIKE 'test%'
      );
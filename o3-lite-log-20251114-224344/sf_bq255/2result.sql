SELECT COUNT(*) AS "COMMIT_MESSAGE_COUNT"
FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_COMMITS AS "C"
JOIN (
        /* Repositories that both use Shell and have Apache-2.0 license */
        SELECT "L"."repo_name"
        FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES AS "L"
        JOIN GITHUB_REPOS.GITHUB_REPOS.LICENSES AS "LI"
          ON "L"."repo_name" = "LI"."repo_name"
        WHERE LOWER(CAST("LI"."license" AS STRING)) = 'apache-2.0'
          AND LOWER(CAST("L"."language" AS STRING)) LIKE '%shell%'
     ) AS "R"
  ON "C"."repo_name" = "R"."repo_name"
WHERE LENGTH("C"."message") > 5
  AND LENGTH("C"."message") < 10000
  AND NOT (
        LOWER(TRIM("C"."message")) LIKE 'merge%'
     OR LOWER(TRIM("C"."message")) LIKE 'update%'
     OR LOWER(TRIM("C"."message")) LIKE 'test%'
  );
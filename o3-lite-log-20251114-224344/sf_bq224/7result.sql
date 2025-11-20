WITH monthly_counts AS (
    SELECT
        t."repo":"name"::STRING                                            AS repo_name,
        SUM(CASE WHEN t."type" = 'ForkEvent'  THEN 1 ELSE 0 END)           AS forks_cnt,
        SUM(CASE WHEN t."type" = 'IssuesEvent' THEN 1 ELSE 0 END)          AS issues_cnt,
        SUM(CASE WHEN t."type" = 'WatchEvent' THEN 1 ELSE 0 END)           AS watches_cnt,
        SUM(CASE WHEN t."type" IN ('ForkEvent','IssuesEvent','WatchEvent') THEN 1 ELSE 0 END) AS total_cnt
    FROM "GITHUB_REPOS_DATE"."MONTH"."_202204" AS t
    WHERE t."type" IN ('ForkEvent','IssuesEvent','WatchEvent')
    GROUP BY t."repo":"name"::STRING
)

SELECT
    mc.repo_name,
    lic."license",
    mc.total_cnt AS combined_forks_issues_watches
FROM monthly_counts AS mc
JOIN "GITHUB_REPOS_DATE"."GITHUB_REPOS"."LICENSES" AS lic
  ON lic."repo_name" = mc.repo_name
WHERE lic."license" IS NOT NULL
ORDER BY mc.total_cnt DESC
LIMIT 1;
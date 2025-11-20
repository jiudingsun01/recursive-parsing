WITH april22_events AS (
    SELECT
        LOWER("repo":"name"::string)   AS repo_name,     -- e.g. owner/project
        "actor":"id"::string           AS actor_id,
        "type"
    FROM "GITHUB_REPOS_DATE"."MONTH"."_202204"
    WHERE "type" IN ('WatchEvent', 'IssuesEvent', 'ForkEvent')
),
activity AS (
    SELECT
        repo_name,
        COUNT(DISTINCT CASE WHEN "type" = 'WatchEvent'  THEN actor_id END) AS watch_cnt,
        COUNT(DISTINCT CASE WHEN "type" = 'IssuesEvent' THEN actor_id END) AS issue_cnt,
        COUNT(DISTINCT CASE WHEN "type" = 'ForkEvent'   THEN actor_id END) AS fork_cnt
    FROM april22_events
    GROUP BY repo_name
),
licensed_repos AS (
    SELECT LOWER("repo_name") AS repo_name
    FROM "GITHUB_REPOS_DATE"."GITHUB_REPOS"."LICENSES"
    WHERE LOWER("license") IN ('artistic-2.0', 'isc', 'mit', 'apache-2.0')
),
python_repos AS (
    SELECT DISTINCT LOWER("repo_name") AS repo_name
    FROM "GITHUB_REPOS_DATE"."GITHUB_REPOS"."SAMPLE_FILES"
    WHERE "ref" = 'refs/heads/master'
      AND LOWER("path") LIKE '%.py'
)
SELECT
    a.repo_name,
    a.watch_cnt + a.issue_cnt + a.fork_cnt AS activity_score
FROM activity       AS a
JOIN licensed_repos AS lr ON a.repo_name = lr.repo_name
JOIN python_repos   AS pr ON a.repo_name = pr.repo_name
ORDER BY activity_score DESC, a.repo_name
LIMIT 1;
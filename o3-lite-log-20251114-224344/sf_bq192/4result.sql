WITH april_events AS (
    /* 1. All public events that happened in April 2022 */
    SELECT
        ("repo":"name")::STRING  AS "repo_name",
        "type"                   AS "event_type",
        ("actor":"id")::STRING   AS "actor_id"
    FROM GITHUB_REPOS_DATE.MONTH."_202204"
    WHERE "public" = TRUE
), agg AS (
    /* 2. Aggregate distinct watchers, issue events, and forks per repository */
    SELECT
        "repo_name",
        COUNT(DISTINCT CASE WHEN "event_type" = 'WatchEvent' THEN "actor_id" END)              AS "watches",
        SUM(CASE WHEN "event_type" IN ('IssuesEvent','IssueCommentEvent') THEN 1 ELSE 0 END)   AS "issues",
        SUM(CASE WHEN "event_type" = 'ForkEvent' THEN 1 ELSE 0 END)                            AS "forks"
    FROM april_events
    GROUP BY "repo_name"
), licensed AS (
    /* 3. Repositories with an allowed license */
    SELECT
        "repo_name"
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.LICENSES
    WHERE LOWER("license") IN ('artistic-2.0', 'isc', 'mit', 'apache-2.0')
), py_repos AS (
    /* 4. Repositories that have at least one `.py` file on the master branch */
    SELECT DISTINCT
        "repo_name"
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.SAMPLE_FILES
    WHERE "ref" = 'refs/heads/master'
      AND LOWER("path") LIKE '%.py'
)
SELECT
    a."repo_name",
    (a."forks" + a."issues" + a."watches") AS "activity_score"
FROM agg      AS a
JOIN licensed AS l ON a."repo_name" = l."repo_name"
JOIN py_repos AS p ON a."repo_name" = p."repo_name"
ORDER BY "activity_score" DESC
LIMIT 1;
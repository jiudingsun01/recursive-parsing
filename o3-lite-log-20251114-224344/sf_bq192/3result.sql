WITH month_events AS (
    /* Every public event in April 2022 */
    SELECT
        /* Repository name extracted whether "repo" is VARIANT or TEXT-JSON */
        PARSE_JSON("repo"):"name"::STRING         AS repo_name,
        "type"                                    AS event_type,
        /* Actor login extracted likewise */
        PARSE_JSON("actor"):"login"::STRING       AS actor_login
    FROM "GITHUB_REPOS_DATE"."MONTH"."_202204"
    WHERE "public" = TRUE
), watches AS (
    SELECT
        repo_name,
        COUNT(DISTINCT actor_login) AS watch_count
    FROM month_events
    WHERE event_type = 'WatchEvent'
    GROUP BY repo_name
), issues AS (
    SELECT
        repo_name,
        COUNT(*) AS issue_count
    FROM month_events
    WHERE event_type IN ('IssuesEvent', 'IssueCommentEvent')
    GROUP BY repo_name
), forks AS (
    SELECT
        repo_name,
        COUNT(*) AS fork_count
    FROM month_events
    WHERE event_type = 'ForkEvent'
    GROUP BY repo_name
), repo_python AS (
    /* Repositories that have at least one .py file on master */
    SELECT DISTINCT "repo_name"
    FROM "GITHUB_REPOS_DATE"."GITHUB_REPOS"."SAMPLE_FILES"
    WHERE "ref" = 'refs/heads/master'
      AND LOWER("path") LIKE '%.py'
), repo_licenses AS (
    /* Repositories with acceptable licenses */
    SELECT
        LOWER("repo_name") AS repo_name
    FROM "GITHUB_REPOS_DATE"."GITHUB_REPOS"."LICENSES"
    WHERE LOWER("license") IN ('artistic-2.0', 'isc', 'mit', 'apache-2.0')
), aggregated AS (
    SELECT
        p."repo_name"                                                AS repo_name,
        COALESCE(w.watch_count, 0)                                   AS watch_count,
        COALESCE(i.issue_count, 0)                                   AS issue_count,
        COALESCE(f.fork_count, 0)                                    AS fork_count,
        COALESCE(w.watch_count, 0) + COALESCE(i.issue_count, 0)
          + COALESCE(f.fork_count, 0)                                AS activity_score
    FROM repo_python p
    JOIN repo_licenses l          ON LOWER(p."repo_name") = l.repo_name
    LEFT JOIN watches  w          ON p."repo_name" = w.repo_name
    LEFT JOIN issues   i          ON p."repo_name" = i.repo_name
    LEFT JOIN forks    f          ON p."repo_name" = f.repo_name
)
SELECT
    repo_name,
    activity_score
FROM aggregated
ORDER BY activity_score DESC
LIMIT 1;
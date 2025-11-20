WITH event_counts AS (
    SELECT
        ( "repo":"name" )::string AS REPO_NAME,
        COUNT(*)                  AS COMBINED_TOTAL                 -- forks + issues + watches
    FROM GITHUB_REPOS_DATE.MONTH."_202204"
    WHERE "type" IN ('ForkEvent', 'IssuesEvent', 'WatchEvent')
    GROUP BY REPO_NAME
),
approved_licenses AS (
    SELECT DISTINCT
        "repo_name" AS REPO_NAME
    FROM GITHUB_REPOS_DATE.GITHUB_REPOS.LICENSES
    WHERE LOWER("license") IN (
        'mit','apache-2.0','bsd-2-clause','bsd-3-clause',
        'gpl-2.0','gpl-3.0','lgpl-2.1','lgpl-3.0',
        'agpl-3.0','epl-1.0','mpl-2.0','unlicense',
        'isc','artistic-2.0','cc0-1.0','cc-by-4.0','wtfpl'
    )
)
SELECT
    ec.REPO_NAME,
    ec.COMBINED_TOTAL
FROM event_counts ec
JOIN approved_licenses al
  ON ec.REPO_NAME = al.REPO_NAME
ORDER BY
    ec.COMBINED_TOTAL DESC
LIMIT 1;
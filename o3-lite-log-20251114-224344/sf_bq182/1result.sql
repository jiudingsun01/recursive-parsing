WITH pull_requests AS (  -- PullRequestEvents on 18-Jan-2023
    SELECT
        "repo":"name"::string AS repo_name
    FROM
        GITHUB_REPOS_DATE.DAY."_20230118"
    WHERE
        "type" = 'PullRequestEvent'
),
primary_repo_language AS (  -- Primary (largest-bytes) language per repo
    SELECT
        repo_name,
        language
    FROM (
        SELECT
            L."repo_name"                                             AS repo_name,
            f.value:"name"::string                                    AS language,
            f.value:"bytes"::number                                   AS bytes,
            ROW_NUMBER() OVER (PARTITION BY L."repo_name"
                               ORDER BY f.value:"bytes"::number DESC) AS rn
        FROM
            GITHUB_REPOS_DATE.GITHUB_REPOS.LANGUAGES L,
            LATERAL FLATTEN(input => L."language") AS f
        WHERE
            f.value:"bytes" IS NOT NULL
    )
    WHERE rn = 1
),
language_pr_counts AS (     -- Count PR events per language
    SELECT
        pl.language,
        COUNT(*) AS pr_event_count
    FROM
        pull_requests pr
        JOIN primary_repo_language pl
          ON pr.repo_name = pl.repo_name
    GROUP BY
        pl.language
)
SELECT
    language
FROM
    language_pr_counts
WHERE
    pr_event_count >= 5
ORDER BY
    language;
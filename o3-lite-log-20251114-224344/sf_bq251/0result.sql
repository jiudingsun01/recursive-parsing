WITH latest_meta AS (  -- keep only the newest release of every package
    SELECT
        LOWER("name")                    AS project,
        "project_urls",
        "home_page",
        ROW_NUMBER() OVER (
            PARTITION BY LOWER("name")
            ORDER BY "upload_time" DESC
        )                                AS rn
    FROM PYPI.PYPI.DISTRIBUTION_METADATA
),
meta_github AS (        -- pull the first GitHub URL we can find
    SELECT
        project,
        COALESCE(
            REGEXP_SUBSTR(TO_VARCHAR("project_urls"),
                           '(https?://github\\.com[^"''\\]\\s]+)', 1, 1, 'e'),
            REGEXP_SUBSTR(TO_VARCHAR("home_page"),
                           '(https?://github\\.com[^"''\\]\\s]+)', 1, 1, 'e')
        )                AS raw_url
    FROM latest_meta
    WHERE rn = 1
),
cleaned_meta AS (       -- strip issue / pull / blob / tree sub-paths & trailing slash
    SELECT
        project,
        RTRIM(
            REGEXP_REPLACE(raw_url,
                           '/(issues|pull|blob|tree)(/.*)?$', '', 1, 0, 'e'),
            '/'
        )                AS github_url
    FROM meta_github
    WHERE raw_url IS NOT NULL
),
downloads AS (          -- aggregate total download counts per project
    SELECT
        LOWER("project") AS project,
        COUNT(*)         AS download_count
    FROM PYPI.PYPI.FILE_DOWNLOADS
    GROUP BY project
),
ranked AS (             -- join metadata with download totals and rank
    SELECT
        c.github_url,
        d.download_count
    FROM cleaned_meta c
    JOIN downloads d USING (project)
    ORDER BY d.download_count DESC
    LIMIT 3
)
SELECT
    github_url
FROM ranked;
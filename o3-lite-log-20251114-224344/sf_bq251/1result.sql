WITH latest_meta AS (
    -- keep only the most recent version per project
    SELECT
        LOWER("name")                    AS project,
        "home_page",
        "project_urls",
        "upload_time",
        ROW_NUMBER() OVER (
            PARTITION BY LOWER("name")
            ORDER BY "upload_time" DESC
        ) AS rn
    FROM PYPI.PYPI.DISTRIBUTION_METADATA
),
meta AS (
    SELECT project, "home_page", "project_urls"
    FROM latest_meta
    WHERE rn = 1
),
candidate_urls AS (   -- collect potential URLs
    SELECT project, "home_page" AS url
    FROM meta
    WHERE "home_page" IS NOT NULL
    
    UNION ALL
    
    SELECT
        project,
        f.value::STRING AS url
    FROM meta,
         LATERAL FLATTEN(INPUT => "project_urls") f
),
github_urls AS (      -- retain only GitHub URLs and clean them
    SELECT
        project,
        REGEXP_REPLACE(
            REGEXP_REPLACE(
                url,
                '/(issues|pull|blob|tree)(/.*)?$',
                '',
                1, 0, 'i'      -- case-insensitive removal of sub-paths
            ),
            '/$',
            ''
        ) AS cleaned_url
    FROM candidate_urls
    WHERE url ILIKE '%github.com/%'
),
github_clean AS (     -- one URL per project
    SELECT
        project,
        MIN(cleaned_url) AS cleaned_url
    FROM github_urls
    GROUP BY project
),
downloads AS (        -- total download count per project
    SELECT
        LOWER("project") AS project,
        COUNT(*)         AS download_count
    FROM PYPI.PYPI.FILE_DOWNLOADS
    GROUP BY LOWER("project")
),
combined AS (         -- join downloads with GitHub repos
    SELECT
        g.cleaned_url,
        d.download_count
    FROM github_clean g
    JOIN downloads d
      ON g.project = d.project
)
SELECT cleaned_url
FROM combined
ORDER BY download_count DESC
LIMIT 3;
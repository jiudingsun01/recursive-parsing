WITH latest_meta AS (                    -- newest version per package
    SELECT
        "name",
        LOWER(REPLACE("name", '_', '-'))          AS canonical_name,
        "home_page",
        "project_urls"::STRING                    AS project_urls_str,
        ROW_NUMBER() OVER (PARTITION BY "name"
                           ORDER BY "upload_time" DESC) AS rn
    FROM PYPI.PYPI.DISTRIBUTION_METADATA
),

meta_urls AS (                           -- extract a GitHub URL
    SELECT
        canonical_name,
        REGEXP_SUBSTR(
            COALESCE(project_urls_str, '') || ' ' || COALESCE("home_page", ''),
            'https?://github\.com/[A-Za-z0-9_.-]+/[A-Za-z0-9_.-]+', 1, 1, 'i'
        ) AS github_url
    FROM latest_meta
    WHERE rn = 1
),

cleaned_urls AS (                        -- remove any trailing slash
    SELECT
        canonical_name,
        REGEXP_REPLACE(github_url, '/$', '') AS github_repo_url
    FROM meta_urls
    WHERE github_url IS NOT NULL
),

download_counts AS (                     -- total downloads per project
    SELECT
        LOWER(REPLACE("project", '_', '-')) AS canonical_project,
        COUNT(*)                            AS total_downloads
    FROM PYPI.PYPI.FILE_DOWNLOADS
    GROUP BY canonical_project
),

ranked_projects AS (                     -- combine counts with URLs
    SELECT
        d.total_downloads,
        c.github_repo_url
    FROM download_counts d
    JOIN cleaned_urls   c
      ON d.canonical_project = c.canonical_name
)

SELECT github_repo_url
FROM ranked_projects
ORDER BY total_downloads DESC
LIMIT 3;
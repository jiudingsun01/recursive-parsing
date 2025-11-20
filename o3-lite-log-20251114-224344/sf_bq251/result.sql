WITH latest_metadata AS (            -- most recent version for each project
    SELECT
        "name"          AS name,
        "version"       AS version,
        "project_urls"  AS project_urls
    FROM PYPI.PYPI.DISTRIBUTION_METADATA
    QUALIFY ROW_NUMBER() OVER (PARTITION BY "name" ORDER BY "upload_time" DESC) = 1
),
extracted_urls AS (                  -- explode project_urls into individual URLs
    SELECT
        lm.name,
        lm.version,
        f.value::STRING AS url
    FROM latest_metadata lm,
         LATERAL FLATTEN ( INPUT => lm.project_urls ) f
),
github_urls AS (                     -- keep only GitHub links and reduce to base repo
    SELECT
        name,
        REGEXP_REPLACE(
            LOWER(url),
            '^.*github\\.com/([^/]+)/([^/]+).*',
            'https://github.com/\\1/\\2'
        ) AS repo_url
    FROM extracted_urls
    WHERE LOWER(url) LIKE '%github.com%'
),
clean_github_urls AS (               -- strip trailing paths like issues, pull, blob, tree
    SELECT DISTINCT
        name,
        REGEXP_REPLACE(
            repo_url,
            '/(issues|pull|blob|tree)(/.*)?$',
            ''
        ) AS clean_url
    FROM github_urls
),
download_counts AS (                 -- total downloads per project
    SELECT
        "project" AS name,
        COUNT(*)  AS download_count
    FROM PYPI.PYPI.FILE_DOWNLOADS
    GROUP BY "project"
),
projects_with_urls AS (              -- intersect with packages that have GitHub URLs
    SELECT
        dc.name,
        dc.download_count,
        cu.clean_url
    FROM download_counts dc
    JOIN clean_github_urls cu
      ON dc.name = cu.name
),
top_projects AS (                    -- top 3 by download count
    SELECT
        clean_url
    FROM projects_with_urls
    ORDER BY download_count DESC
    LIMIT 3
)
SELECT
    clean_url
FROM top_projects;
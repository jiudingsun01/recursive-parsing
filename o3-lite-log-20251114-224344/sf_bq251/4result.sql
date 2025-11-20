WITH latest_md AS (
    SELECT
        "name",
        "version",
        "project_urls",
        "home_page",
        "upload_time",
        ROW_NUMBER() OVER (PARTITION BY "name" ORDER BY "upload_time" DESC) AS rn
    FROM PYPI.PYPI.DISTRIBUTION_METADATA
),
md AS (   -- newest version, gather all candidate URLs
    SELECT
        "name",
        "home_page" AS url
    FROM latest_md
    WHERE rn = 1 AND "home_page" IS NOT NULL

    UNION ALL

    SELECT
        l."name",
        f.value::string AS url
    FROM latest_md l,
         LATERAL FLATTEN(INPUT => l."project_urls") f
    WHERE l.rn = 1
),
github_urls AS (   -- keep only github links, clean to repo root
    SELECT
        "name",
        REGEXP_REPLACE(
            REGEXP_REPLACE(
                url,
                '^https?://github\.com/([^/]+/[^/]+)/?.*$',
                'https://github.com/\\1',
                1, 0, 'i'
            ),
            '\.git$',
            '',
            1, 0, 'i'
        ) AS cleaned_url
    FROM md
    WHERE url ILIKE '%github.com/%'
),
distinct_urls AS (   -- one canonical URL per package
    SELECT
        "name",
        MIN(cleaned_url) AS cleaned_url
    FROM github_urls
    GROUP BY "name"
),
downloads AS (   -- total download counts
    SELECT
        LOWER("project") AS name,
        COUNT(*) AS download_count
    FROM PYPI.PYPI.FILE_DOWNLOADS
    GROUP BY LOWER("project")
),
joined AS (   -- combine counts with github URLs
    SELECT
        d.name,
        d.download_count,
        du.cleaned_url
    FROM downloads d
    JOIN distinct_urls du
      ON d.name = LOWER(du."name")
)
SELECT
    cleaned_url
FROM joined
ORDER BY download_count DESC
LIMIT 3;
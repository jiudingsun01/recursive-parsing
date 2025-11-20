WITH download_counts AS (
    /* total downloads per project (case-insensitive) */
    SELECT
        LOWER("project") AS name,
        COUNT(*)         AS download_count
    FROM PYPI.PYPI.FILE_DOWNLOADS
    GROUP BY LOWER("project")
),
latest_meta AS (
    /* newest uploaded version for every project */
    SELECT *
    FROM (
        SELECT
            d.*,
            ROW_NUMBER() OVER (PARTITION BY LOWER(d."name") ORDER BY d."upload_time" DESC) AS rn
        FROM PYPI.PYPI.DISTRIBUTION_METADATA d
    )
    WHERE rn = 1
),
all_urls AS (
    /* gather possible GitHub URLs from project_urls and home_page */
    SELECT
        LOWER(m."name")                    AS name,
        val.value::string                  AS raw_url
    FROM latest_meta m,
         LATERAL FLATTEN(input => m."project_urls") AS val

    UNION ALL

    SELECT
        LOWER(m."name")     AS name,
        m."home_page"::string AS raw_url
    FROM latest_meta m
),
github_urls AS (
    /* keep GitHub links and reduce them to the repo root */
    SELECT DISTINCT
        name,
        REGEXP_REPLACE(
            raw_url,
            '^https?://github\\.com/([^/]+/[^/]+)(/.*)?$',
            'https://github.com/\\1',
            1, 0, 'i'
        ) AS github_url
    FROM all_urls
    WHERE raw_url ILIKE '%github.com/%'
),
packages_with_urls AS (
    SELECT
        d.download_count,
        MIN(g.github_url) AS github_url   -- single cleaned URL per package
    FROM download_counts d
    JOIN github_urls g
      ON g.name = d.name
    GROUP BY d.name, d.download_count
)
SELECT
    github_url
FROM packages_with_urls
ORDER BY download_count DESC
LIMIT 3;
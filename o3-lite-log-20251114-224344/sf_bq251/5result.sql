WITH latest_metadata AS (
    SELECT
        dm."name"          AS "NAME",
        dm."version"       AS "VERSION",
        dm."project_urls"  AS "PROJECT_URLS",
        dm."home_page"     AS "HOME_PAGE",
        ROW_NUMBER() OVER (PARTITION BY dm."name" ORDER BY dm."upload_time" DESC) AS rn
    FROM PYPI.PYPI.DISTRIBUTION_METADATA dm
),
all_urls AS (
    /* URLs from PROJECT_URLS */
    SELECT
        lm."NAME",
        f.value::string AS raw_url
    FROM latest_metadata lm,
         LATERAL FLATTEN(input => lm."PROJECT_URLS") f
    WHERE lm.rn = 1

    UNION ALL

    /* Fallback to HOME_PAGE */
    SELECT
        lm."NAME",
        lm."HOME_PAGE" AS raw_url
    FROM latest_metadata lm
    WHERE lm.rn = 1
      AND lm."HOME_PAGE" IS NOT NULL
),
github_urls AS (
    SELECT
        "NAME",
        REGEXP_REPLACE(
            REGEXP_REPLACE(LOWER(raw_url),
                           '(https?://github\.com/[^/]+/[^/]+).*', '\\1'),
            '/$',
            ''
        ) AS cleaned_url
    FROM all_urls
    WHERE raw_url ILIKE '%github.com/%'
),
one_repo_per_pkg AS (
    SELECT
        "NAME",
        MIN(cleaned_url) AS cleaned_url     -- choose a deterministic URL per package
    FROM github_urls
    GROUP BY "NAME"
),
downloads AS (
    SELECT
        "project" AS "NAME",
        COUNT(*)  AS download_count
    FROM PYPI.PYPI.FILE_DOWNLOADS
    GROUP BY "project"
),
top_packages AS (
    SELECT
        r.cleaned_url,
        d.download_count,
        ROW_NUMBER() OVER (ORDER BY d.download_count DESC) AS rn
    FROM one_repo_per_pkg r
    JOIN downloads d
      ON r."NAME" = d."NAME"
)
SELECT cleaned_url
FROM top_packages
WHERE rn <= 3;
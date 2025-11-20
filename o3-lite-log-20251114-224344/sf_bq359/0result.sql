WITH primary_language_js AS (
    /* Identify repos whose largest-byte language is JavaScript */
    SELECT
        sub."repo_name"
    FROM (
        SELECT
            l."repo_name",
            f.value:"name"::STRING  AS lang_name,
            f.value:"bytes"::NUMBER AS lang_bytes,
            ROW_NUMBER() OVER (PARTITION BY l."repo_name"
                               ORDER BY f.value:"bytes"::NUMBER DESC) AS rn
        FROM
            "GITHUB_REPOS"."GITHUB_REPOS"."LANGUAGES" AS l,
            LATERAL FLATTEN(input => l."language") AS f
    ) sub
    WHERE sub.rn = 1
      AND sub.lang_name = 'JavaScript'
),
commit_totals AS (
    /* Count commits for every repository */
    SELECT
        c."repo_name",
        COUNT(*) AS commit_count
    FROM
        "GITHUB_REPOS"."GITHUB_REPOS"."SAMPLE_COMMITS" AS c
    GROUP BY
        c."repo_name"
)
SELECT
    p."repo_name",
    ct.commit_count
FROM
    primary_language_js AS p
    JOIN commit_totals AS ct
      ON p."repo_name" = ct."repo_name"
ORDER BY
    ct.commit_count DESC
LIMIT 2;
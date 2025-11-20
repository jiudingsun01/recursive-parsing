WITH readme_files AS (
    /* 1. Locate README.md files and their contents */
    SELECT
        sf."repo_name",
        sc."content"
    FROM
        GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES     sf
        JOIN GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS sc
              ON sf."id" = sc."id"
    WHERE
        LOWER(sf."path") LIKE '%readme.md'          -- any README.md path
),
readme_lines AS (
    /* 2. Split each README into individual lines */
    SELECT
        rf."repo_name",
        TRIM(fl.value::string)  AS line
    FROM
        readme_files rf,
        LATERAL FLATTEN(INPUT => SPLIT(rf."content", '\n')) fl
),
cleaned_lines AS (
    /* 3. Keep only non-empty, non-comment lines */
    SELECT
        "repo_name",
        line
    FROM
        readme_lines
    WHERE
        line <> ''
        AND NOT REGEXP_LIKE(line, '^\s*(#|//)')
),
repo_langs AS (
    /* 4. Explode language info per repository */
    SELECT
        lg."repo_name",
        TRIM(
            CASE
                WHEN l.key IS NULL
                     OR REGEXP_LIKE(l.key::string, '^[0-9]+$')
                     THEN l.value::string    -- array element
                ELSE l.key::string          -- object key
            END
        ) AS lang
    FROM
        GITHUB_REPOS.GITHUB_REPOS.LANGUAGES lg,
        LATERAL FLATTEN(INPUT => lg."language") l
    WHERE
        COALESCE(l.key::string, l.value::string) IS NOT NULL
        AND TRIM(
                CASE
                    WHEN l.key IS NULL
                         OR REGEXP_LIKE(l.key::string, '^[0-9]+$')
                         THEN l.value::string
                    ELSE l.key::string
                END
            ) <> ''
),
line_langs AS (
    /* 5. Attach languages to every kept line via repository */
    SELECT
        cl.line,
        rl.lang
    FROM
        cleaned_lines cl
        JOIN repo_langs rl
          ON cl."repo_name" = rl."repo_name"
),
aggregated AS (
    /* 6. Aggregate: frequency and comma-separated, alphabetically sorted languages */
    SELECT
        line,
        COUNT(*) AS frequency,
        LISTAGG(DISTINCT lang, ',') WITHIN GROUP (ORDER BY lang) AS languages
    FROM
        line_langs
    GROUP BY
        line
)
SELECT
    line       AS "LINE",
    frequency  AS "FREQUENCY",
    languages  AS "LANGUAGES"
FROM
    aggregated
ORDER BY
    frequency DESC;
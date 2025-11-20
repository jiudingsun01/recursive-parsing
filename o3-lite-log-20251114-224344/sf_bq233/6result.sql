WITH relevant_files AS (
    SELECT
        sc."content",
        CASE
            WHEN LOWER(sc."sample_path") LIKE '%.py' THEN 'Python'
            WHEN LOWER(sc."sample_path") LIKE '%.r'  THEN 'R'
        END                                                       AS "language"
    FROM
        GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS sc
    WHERE
        sc."binary" = FALSE
        AND (LOWER(sc."sample_path") LIKE '%.py' OR LOWER(sc."sample_path") LIKE '%.r')
),                                                          -- keep only *.py and *.r text files
lines AS (                                                   -- break every file into individual lines
    SELECT
        rf."language",
        TRIM(f.value) AS "line"
    FROM
        relevant_files rf,
        LATERAL FLATTEN(INPUT => SPLIT(rf."content", '\n')) f
),                                                          -- extract python modules
python_modules AS (
    /* lines of form: from X import ... */
    SELECT
        'Python'                                                   AS "language",
        LOWER(
            REGEXP_SUBSTR(
                l."line",
                '^[[:space:]]*from[[:space:]]+([A-Za-z_][A-Za-z0-9_\\.]*)[[:space:]]+import',
                1, 1, 'i', 1
            )
        )                                                          AS "module"
    FROM lines l
    WHERE l."language" = 'Python'
      AND REGEXP_SUBSTR(
              l."line",
              '^[[:space:]]*from[[:space:]]+([A-Za-z_][A-Za-z0-9_\\.]*)[[:space:]]+import',
              1, 1, 'i', 1
          ) IS NOT NULL

    UNION ALL

    /* lines of form: import X [, Y ...]  --> only first entry X is kept */
    SELECT
        'Python',
        LOWER(
            REGEXP_SUBSTR(
                l."line",
                '^[[:space:]]*import[[:space:]]+([A-Za-z_][A-Za-z0-9_\\.]*)',
                1, 1, 'i', 1
            )
        )
    FROM lines l
    WHERE l."language" = 'Python'
      AND REGEXP_SUBSTR(
              l."line",
              '^[[:space:]]*import[[:space:]]+([A-Za-z_][A-Za-z0-9_\\.]*)',
              1, 1, 'i', 1
          ) IS NOT NULL
),                                                          -- extract r libraries
r_libraries AS (
    SELECT
        'R'                                                      AS "language",
        LOWER(
            REGEXP_SUBSTR(
                l."line",
                '^[[:space:]]*library[[:space:]]*\\([[:space:]]*[\'"]?([A-Za-z0-9_\\.]+)[\'"]?[[:space:]]*\\)',
                1, 1, 'i', 1
            )
        )                                                      AS "module"
    FROM lines l
    WHERE l."language" = 'R'
      AND REGEXP_SUBSTR(
              l."line",
              '^[[:space:]]*library[[:space:]]*\\([[:space:]]*[\'"]?([A-Za-z0-9_\\.]+)[\'"]?[[:space:]]*\\)',
              1, 1, 'i', 1
          ) IS NOT NULL
),                                                          -- combine
all_modules AS (
    SELECT * FROM python_modules
    UNION ALL
    SELECT * FROM r_libraries
)
SELECT
    "language",
    "module",
    COUNT(*) AS "occurrences"
FROM
    all_modules
GROUP BY
    "language",
    "module"
ORDER BY
    "language",
    "occurrences" DESC;
/*  1.  Get, for every repository, the list of languages it contains    */
WITH repo_languages AS (
    SELECT
        l."repo_name",
        ARRAY_SORT(
            ARRAY_DISTINCT(
                ARRAY_AGG(lang.VALUE::string)
            )
        )                                                   AS langs
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES  l,
         LATERAL FLATTEN(                      /* works for objects or arrays */
             INPUT => CASE
                         WHEN IS_OBJECT(l."language") THEN OBJECT_KEYS(l."language")
                         WHEN IS_ARRAY (l."language") THEN l."language"
                         ELSE NULL
                      END
         ) lang
    GROUP BY l."repo_name"
),

/*  2.  Extract every non-empty, non-commented line appearing in any README.md */
readme_lines AS (
    SELECT
        f."repo_name",
        TRIM(ln.VALUE::string)                             AS line
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES     f
    JOIN GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS  c
              ON f."id" = c."id"
         , LATERAL SPLIT_TO_TABLE(c."content", '\n') ln
    WHERE  LOWER(f."path") LIKE '%readme.md'               -- README files
      AND  TRIM(ln.VALUE) <> ''                            -- non-empty
      AND  NOT REGEXP_LIKE(TRIM(ln.VALUE), '^(#|//)')      -- not starting with # or //
),

/*  3.  Combine each line with the languages of the repo in which it occurs */
line_repo_langs AS (
    SELECT
        rl.line,
        rl."repo_name",
        lg.VALUE::string                                   AS language
    FROM readme_lines             rl
    JOIN repo_languages           pl  ON rl."repo_name" = pl."repo_name"
         , LATERAL FLATTEN (INPUT => pl.langs) lg
)

/*  4.  Produce final statistics                                           */
SELECT
    line,
    COUNT(DISTINCT "repo_name")                            AS frequency,
    ARRAY_TO_STRING(
        ARRAY_SORT(
            ARRAY_DISTINCT(ARRAY_AGG(DISTINCT language))
        ),
        ','
    )                                                      AS languages
FROM line_repo_langs
GROUP BY line
ORDER BY frequency DESC;
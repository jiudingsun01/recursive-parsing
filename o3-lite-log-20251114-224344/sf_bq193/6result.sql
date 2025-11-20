WITH readme_lines AS (
    /* 1. Extract every non-empty, non-comment line from files named README.md */
    SELECT
        sf."repo_name"                            AS repo_name,
        TRIM(fl.value::string)                    AS line
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES        sf
    JOIN GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS     sc
         ON sc."id" = sf."id"
         , LATERAL FLATTEN( INPUT => SPLIT(sc."content", '\n') ) fl
    WHERE LOWER(sf."path") LIKE '%readme.md'            -- README.md files
      AND TRIM(fl.value::string) <> ''                  -- non-empty lines
      AND NOT REGEXP_LIKE(TRIM(fl.value::string) , '^(#|//)')  -- not comments
),
repo_languages AS (
    /* 2. Expand JSON array of languages for each repository */
    SELECT
        l."repo_name",
        TRIM(f.value::string) AS language
    FROM GITHUB_REPOS.GITHUB_REPOS.LANGUAGES  l,
         LATERAL FLATTEN( INPUT => PARSE_JSON(l."language") ) f
)
/* 3. Count occurrences and collect languages */
SELECT
    rl.line                                            AS "LINE",
    COUNT(*)                                           AS "FREQUENCY",
    ARRAY_TO_STRING(
        ARRAY_SORT( ARRAY_AGG(DISTINCT rl_lang.language) ),
        ','
    )                                                  AS "LANGUAGES"
FROM readme_lines rl
LEFT JOIN repo_languages rl_lang
       ON rl.repo_name = rl_lang."repo_name"
GROUP BY rl.line
ORDER BY "FREQUENCY" DESC;
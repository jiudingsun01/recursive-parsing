WITH
-- 1.  Every repository and its programming languages (one row per language)
REPO_LANGS AS (
    SELECT DISTINCT
           l."repo_name",
           /* for objects take the KEY, for arrays take the VALUE */
           COALESCE(f.key, f.value)::string        AS lang
    FROM   GITHUB_REPOS.GITHUB_REPOS.LANGUAGES l,
           LATERAL FLATTEN (INPUT => l."language") f
    WHERE  COALESCE(f.key, f.value) IS NOT NULL
),

-- 2.  All lines from README.md files that are non-empty and not comments
README_LINES AS (
    SELECT DISTINCT
           sf."repo_name",
           TRIM(f.value::string)                   AS line
    FROM   GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES     sf
    JOIN   GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS  sc
           ON sf."id" = sc."id",
           LATERAL FLATTEN (INPUT => SPLIT(REGEXP_REPLACE(sc."content", '\r\n', '\n'), '\n')) f
    WHERE  UPPER(sf."path") LIKE '%README.MD'          -- README.md files
      AND  TRIM(f.value::string) <> ''                 -- non-empty
      AND  NOT REGEXP_LIKE(TRIM(f.value::string), '^(#|//)')  -- not starting with # or //
)

-- 3.  Aggregate: frequency of each line and list of languages (alphabetically)
SELECT
       rl.line,
       COUNT(DISTINCT rl."repo_name")                            AS frequency,
       LISTAGG(DISTINCT rlang.lang, ',') WITHIN GROUP (ORDER BY rlang.lang) AS languages
FROM   README_LINES rl
LEFT   JOIN REPO_LANGS rlang
       ON rl."repo_name" = rlang."repo_name"
GROUP  BY rl.line
ORDER  BY frequency DESC;
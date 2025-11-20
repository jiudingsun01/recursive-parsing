WITH code_files AS (
    SELECT 
        f."id",
        f."path",
        c."content"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_FILES AS f
    JOIN GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS AS c
        ON f."id" = c."id"
    WHERE  LOWER(f."path") LIKE '%.py'
        OR LOWER(f."path") LIKE '%.r'
        OR LOWER(f."path") LIKE '%.rmd'
        OR LOWER(f."path") LIKE '%.ipynb'
),
lines AS (
    -- split every file into individual lines
    SELECT  
        "id",
        "path",
        TRIM(value) AS line
    FROM code_files,
         LATERAL SPLIT_TO_TABLE("content", '\n')
),
extracted AS (
    -- try to capture module/library names from various import/load syntaxes
    SELECT
        COALESCE(
            LOWER(REGEXP_SUBSTR(line, '\\bimport\\s+([A-Za-z0-9_\\.]+)', 1, 1, 'e', 1)),
            LOWER(REGEXP_SUBSTR(line, '\\bfrom\\s+([A-Za-z0-9_\\.]+)',   1, 1, 'e', 1)),
            LOWER(REGEXP_SUBSTR(line, '\\blibrary\\s*\\(\\s*[\']?([A-Za-z0-9_\\.]+)', 1, 1, 'e', 1)),
            LOWER(REGEXP_SUBSTR(line, '\\brequire\\s*\\(\\s*[\']?([A-Za-z0-9_\\.]+)', 1, 1, 'e', 1))
        ) AS module
    FROM lines
),
module_counts AS (
    SELECT 
        module,
        COUNT(*) AS import_count
    FROM extracted
    WHERE module IS NOT NULL
    GROUP BY module
),
ordered_modules AS (
    SELECT 
        module,
        import_count,
        ROW_NUMBER() OVER (ORDER BY import_count DESC, module) AS rn
    FROM module_counts
)
SELECT 
    module       AS second_most_frequent_module,
    import_count AS times_imported
FROM ordered_modules
WHERE rn = 2;
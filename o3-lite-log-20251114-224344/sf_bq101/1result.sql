WITH java_sources AS (
    -- step 1: keep only Java source files
    SELECT 
        "id",
        "content"
    FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE LOWER("sample_path") LIKE '%.java'
), lines AS (
    -- step 2: split each file into individual lines
    SELECT 
        s."id",
        TRIM(f.value)::STRING AS line
    FROM java_sources s,
         LATERAL FLATTEN(INPUT => SPLIT(s."content", '\n')) f
), import_lines AS (
    -- step 3: retain valid import statements and extract the imported path
    SELECT 
        -- first, grab the full import path (including potential class or '*')
        REGEXP_SUBSTR(
            line,
            '^import\\s+(static\\s+)?([A-Za-z0-9_\\.\\*]+)\\s*;',
            1,      -- start position
            1,      -- first occurrence
            'e',    -- enable sub‐expression (capturing groups)
            2       -- return the 2nd capturing group (the package path)
        ) AS full_path
    FROM lines
    WHERE line ILIKE 'import %'  -- quick filter
      AND REGEXP_SUBSTR(
              line,
              '^import\\s+(static\\s+)?([A-Za-z0-9_\\.\\*]+)\\s*;',
              1, 1, 'e', 2
          ) IS NOT NULL
), clean_packages AS (
    -- step 4: strip trailing .* or .ClassName to keep only the package part
    SELECT 
        REGEXP_REPLACE(full_path, '\\.[^.]+$','') AS package_name
    FROM import_lines
), pkg_counts AS (
    -- step 5: count occurrences of each package
    SELECT 
        package_name,
        COUNT(*) AS freq
    FROM clean_packages
    GROUP BY package_name
)
-- step 6: return top 10 most frequently imported packages
SELECT 
    package_name,
    freq
FROM pkg_counts
ORDER BY freq DESC
LIMIT 10;
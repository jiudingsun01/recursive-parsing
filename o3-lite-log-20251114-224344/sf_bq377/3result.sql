WITH json_files AS (
    -- Keep only JSON files whose content can be parsed
    SELECT 
        PARSE_JSON("content") AS js
    FROM 
        GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
    WHERE 
        LOWER("sample_path") LIKE '%.json'          -- file looks like JSON
        AND TRY_PARSE_JSON("content") IS NOT NULL   -- content is valid JSON
        AND PARSE_JSON("content"):"require" IS NOT NULL  -- has a "require" section
),
required_packages AS (
    -- Grab each package name (the keys of the "require" object)
    SELECT 
        f.value::string AS package_name
    FROM 
        json_files,
        LATERAL FLATTEN(input => OBJECT_KEYS(js:"require")) f
)
-- Count how often each package name appears
SELECT 
    package_name,
    COUNT(*) AS frequency
FROM 
    required_packages
GROUP BY 
    package_name
ORDER BY 
    frequency DESC,
    package_name;
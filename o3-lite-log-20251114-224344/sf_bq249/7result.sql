SELECT
  CASE 
    WHEN REGEXP_LIKE(line, '[ \t]+$') THEN 'trailing'       -- line ends with blank space or tab
    WHEN REGEXP_LIKE(line, '^ ')      THEN 'Space'          -- line starts with a space
    ELSE 'Other'                                            -- all other lines
  END                               AS "Category",
  COUNT(*)                          AS "Total_Occurrences"
FROM (
    SELECT 
        f.value::string AS line
    FROM (
        SELECT REGEXP_REPLACE("content", '\\r\\n', '\n') AS cleaned_content
        FROM GITHUB_REPOS.GITHUB_REPOS.SAMPLE_CONTENTS
        WHERE "content" IS NOT NULL
          AND ("binary" IS NULL OR "binary" = FALSE)      -- exclude binaries
    ) c,
    LATERAL FLATTEN(input => SPLIT(c.cleaned_content, '\n')) f   -- split into individual lines
) lines
GROUP BY "Category"
ORDER BY "Category";
WITH
-- 1.  Customers that have 1-3 musical preferences
c_pref AS (
    SELECT 
        mp."CustomerID",
        MAX(CASE WHEN mp."PreferenceSeq" = 1 THEN mp."StyleID" END) AS pref1,
        MAX(CASE WHEN mp."PreferenceSeq" = 2 THEN mp."StyleID" END) AS pref2,
        COUNT(*) AS pref_cnt
    FROM "Musical_Preferences" mp
    GROUP BY mp."CustomerID"
    HAVING pref_cnt <= 3          -- up to three preferences
       AND pref1 IS NOT NULL      -- must have first preference
       AND pref2 IS NOT NULL      -- must have second preference
),
-- 2.  Entertainers that have 1-3 style strengths
e_style AS (
    SELECT 
        es."EntertainerID",
        MAX(CASE WHEN es."StyleStrength" = 1 THEN es."StyleID" END) AS str1,
        MAX(CASE WHEN es."StyleStrength" = 2 THEN es."StyleID" END) AS str2,
        COUNT(*) AS style_cnt
    FROM "Entertainer_Styles" es
    GROUP BY es."EntertainerID"
    HAVING style_cnt <= 3         -- up to three style strengths
       AND str1 IS NOT NULL       -- must have first strength
       AND str2 IS NOT NULL       -- must have second strength
)
-- 3.  Match entertainer strengths to customer preferences (either order)
SELECT DISTINCT 
       e."EntStageName",
       c."CustLastName"
FROM      e_style       AS es
JOIN      "Entertainers" AS e ON e."EntertainerID" = es."EntertainerID"
JOIN      c_pref        AS cp ON  (cp.pref1 = es.str1 AND cp.pref2 = es.str2)
                              OR (cp.pref1 = es.str2 AND cp.pref2 = es.str1)
JOIN      "Customers"   AS c  ON c."CustomerID" = cp."CustomerID"
ORDER BY  e."EntStageName", c."CustLastName";
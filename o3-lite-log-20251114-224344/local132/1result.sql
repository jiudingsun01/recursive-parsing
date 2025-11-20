WITH
-- 1.  Entertainers who have 1-3 style strengths and whose first two strengths are known
ent AS (
    SELECT 
        e."EntertainerID",
        e."EntStageName",
        MAX(CASE WHEN es."StyleStrength" = 1 THEN es."StyleID" END) AS style1,
        MAX(CASE WHEN es."StyleStrength" = 2 THEN es."StyleID" END) AS style2,
        COUNT(*) AS style_cnt
    FROM "Entertainers"          AS e
    JOIN "Entertainer_Styles"    AS es ON e."EntertainerID" = es."EntertainerID"
    GROUP BY e."EntertainerID"
    HAVING style_cnt <= 3
       AND style1 IS NOT NULL
       AND style2 IS NOT NULL
),
-- 2.  Customers who have 1-3 musical preferences and whose first two preferences are known
cust AS (
    SELECT
        c."CustomerID",
        c."CustLastName",
        MAX(CASE WHEN mp."PreferenceSeq" = 1 THEN mp."StyleID" END) AS pref1,
        MAX(CASE WHEN mp."PreferenceSeq" = 2 THEN mp."StyleID" END) AS pref2,
        COUNT(*) AS pref_cnt
    FROM "Customers"             AS c
    JOIN "Musical_Preferences"   AS mp ON c."CustomerID" = mp."CustomerID"
    GROUP BY c."CustomerID"
    HAVING pref_cnt <= 3
       AND pref1 IS NOT NULL
       AND pref2 IS NOT NULL
)
-- 3.  Match entertainer strengths 1 & 2 with customer preferences 1 & 2 (in either order)
SELECT DISTINCT
       ent."EntStageName",
       cust."CustLastName"
FROM   ent
JOIN   cust
       ON (cust.pref1 = ent.style1 AND cust.pref2 = ent.style2)
       OR (cust.pref1 = ent.style2 AND cust.pref2 = ent.style1)
ORDER  BY ent."EntStageName", cust."CustLastName";
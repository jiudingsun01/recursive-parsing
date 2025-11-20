WITH ent_styles AS (
    SELECT
        "EntertainerID",
        MAX(CASE WHEN "StyleStrength" = 1 THEN "StyleID" END) AS Style1,
        MAX(CASE WHEN "StyleStrength" = 2 THEN "StyleID" END) AS Style2
    FROM "Entertainer_Styles"
    GROUP BY "EntertainerID"
    HAVING COUNT(*) <= 3
       AND MAX(CASE WHEN "StyleStrength" = 1 THEN "StyleID" END) IS NOT NULL
       AND MAX(CASE WHEN "StyleStrength" = 2 THEN "StyleID" END) IS NOT NULL
),
cust_prefs AS (
    SELECT
        "CustomerID",
        MAX(CASE WHEN "PreferenceSeq" = 1 THEN "StyleID" END) AS Pref1,
        MAX(CASE WHEN "PreferenceSeq" = 2 THEN "StyleID" END) AS Pref2
    FROM "Musical_Preferences"
    GROUP BY "CustomerID"
    HAVING COUNT(*) <= 3
       AND MAX(CASE WHEN "PreferenceSeq" = 1 THEN "StyleID" END) IS NOT NULL
       AND MAX(CASE WHEN "PreferenceSeq" = 2 THEN "StyleID" END) IS NOT NULL
)
SELECT DISTINCT
       e."EntStageName",
       c."CustLastName"
FROM ent_styles es
JOIN cust_prefs cp
         ON (es.Style1 = cp.Pref1 AND es.Style2 = cp.Pref2)
         OR (es.Style1 = cp.Pref2 AND es.Style2 = cp.Pref1)
JOIN "Entertainers" e ON e."EntertainerID" = es."EntertainerID"
JOIN "Customers"   c ON c."CustomerID"   = cp."CustomerID"
ORDER BY e."EntStageName", c."CustLastName";
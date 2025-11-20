-- 1.  Aggregate 2014 outpatient costs per provider  
WITH outpatient AS (  
    SELECT  
        provider_id,  
        SUM(outpatient_services * average_total_payments) AS total_outpatient_cost  
    FROM `bigquery-public-data.cms_medicare.outpatient_charges_2014`  
    GROUP BY provider_id  
),  

-- 2.  Aggregate 2014 inpatient costs per provider  
inpatient AS (  
    SELECT  
        provider_id,  
        SUM(total_discharges * average_total_payments) AS total_inpatient_cost  
    FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014`  
    GROUP BY provider_id  
),  

-- 3.  Combine inpatient + outpatient costs  
combined AS (  
    SELECT  
        COALESCE(o.provider_id, i.provider_id)                                           AS provider_id,  
        COALESCE(o.total_outpatient_cost, 0)                                             AS total_outpatient_cost,  
        COALESCE(i.total_inpatient_cost, 0)                                              AS total_inpatient_cost,  
        COALESCE(o.total_outpatient_cost, 0) + COALESCE(i.total_inpatient_cost, 0)       AS combined_cost  
    FROM outpatient AS o  
    FULL JOIN inpatient AS i  
    ON o.provider_id = i.provider_id  
),  

-- 4.  Pull a single (representative) provider name for each provider_id  
provider_names AS (  
    SELECT  
        provider_id,  
        ANY_VALUE(provider_name) AS provider_name   -- same id has same name across rows  
    FROM (  
        SELECT provider_id, provider_name FROM `bigquery-public-data.cms_medicare.outpatient_charges_2014`  
        UNION ALL  
        SELECT provider_id, provider_name FROM `bigquery-public-data.cms_medicare.inpatient_charges_2014`  
    )  
    GROUP BY provider_id  
)  

-- 5.  Return provider with the highest combined cost  
SELECT  
    c.provider_id,  
    pn.provider_name,  
    c.combined_cost  
FROM combined AS c  
JOIN provider_names AS pn  
  ON c.provider_id = pn.provider_id  
ORDER BY c.combined_cost DESC  
LIMIT 1;
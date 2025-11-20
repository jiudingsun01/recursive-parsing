WITH earliest_inventory AS (
    /* 1:  FIFO ‑ pick the inventory record that was bought first;
          if several share that date, take the one with the smallest qty   */
    SELECT  i.product_id,
            i.qty                 AS inv_qty,
            ROW_NUMBER() OVER (
                  PARTITION BY i.product_id
                  ORDER BY p.purchased ASC,          -- earliest purchase first
                           i.qty ASC                 -- then smallest quantity
            ) AS rn
    FROM    inventory  AS i
    JOIN    purchases  AS p
           ON p.id = i.purchase_id
),
usable_inventory AS (
    /* 2: keep only the single, FIFO-chosen inventory row for every product */
    SELECT product_id,
           inv_qty
    FROM   earliest_inventory
    WHERE  rn = 1
),
pick_analysis AS (
    /* 3: compare every order-line with the (FIFO) inventory row
          and keep only the overlapping quantity                       */
    SELECT  ol.product_id,
            ol.qty                           AS order_qty,
            ui.inv_qty,
            CASE                                  -- overlap (picked) qty
                 WHEN ui.inv_qty IS NULL
                      THEN 0.0
                 WHEN ol.qty < ui.inv_qty
                      THEN ol.qty
                 ELSE ui.inv_qty
            END                             AS picked_qty
    FROM    orderlines        AS ol
    LEFT JOIN usable_inventory AS ui
           ON ui.product_id = ol.product_id
),
pick_percentage AS (
    /* 4: compute the pick percentage for each order-line */
    SELECT  product_id,
            CAST(picked_qty AS REAL) / order_qty AS pick_pct
    FROM    pick_analysis
    WHERE   order_qty > 0
)
/* 5: average the pick percentages per product name             */
SELECT      pr.name                    AS product_name,
            ROUND(AVG(pick_pct), 4)    AS avg_pick_percentage
FROM        pick_percentage  AS pp
JOIN        products         AS pr
       ON   pr.id = pp.product_id
GROUP BY    pr.name
ORDER BY    pr.name;
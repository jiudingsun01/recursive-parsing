WITH token_addresses AS (
    SELECT '0x0d8775f648430679a709e98d2b0cb6250d2887ef0' AS token_addr
    UNION ALL
    SELECT '0x1e15c05cbad367f044cbfbafda3d9a1510db5513'
),                                                                              
transfers AS (                                                                   
    /* outgoing amounts (negative) */                                            
    SELECT                                                                        
        LOWER("from_address") AS address,                                         
        -TRY_CAST("value" AS DECIMAL(38,0)) AS delta                              
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS t                                 
    JOIN token_addresses a                                                       
      ON LOWER(t."token_address") = a.token_addr                                  
                                                                                 
    UNION ALL                                                                    
                                                                                 
    /* incoming amounts (positive) */                                            
    SELECT                                                                        
        LOWER("to_address")   AS address,                                         
        TRY_CAST("value" AS DECIMAL(38,0))  AS delta                              
    FROM CRYPTO.CRYPTO_ETHEREUM.TOKEN_TRANSFERS t                                 
    JOIN token_addresses a                                                       
      ON LOWER(t."token_address") = a.token_addr                                  
),                                                                              
net_changes AS (                                                                 
    SELECT                                                                        
        address,                                                                  
        SUM(delta) AS net_change                                                  
    FROM transfers                                                                
    WHERE address <> '0x0000000000000000000000000000000000000000'                 
    GROUP BY address                                                              
)                                                                               
SELECT                                                                           
    address,                                                                      
    ABS(net_change) AS absolute_balance_difference                                
FROM net_changes                                                                 
ORDER BY absolute_balance_difference DESC                                        
LIMIT 6;
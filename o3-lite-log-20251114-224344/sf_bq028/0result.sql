WITH ranked_packages AS (
    SELECT column1 AS package_name,
           column2 AS version,
           column3 AS stars
    FROM VALUES
        ('react',          '18.2.0', 225000),
        ('vue',            '3.3.4',  205000),
        ('next',           '14.2.0', 118000),
        ('react-native',   '0.73.5', 115000),
        ('axios',          '1.6.4',  113000),
        ('angular',        '17.1.0',  92000),
        ('tailwindcss',    '3.4.1',   75000),
        ('svelte',         '4.2.12',  72000)
)
SELECT 
    package_name,
    version,
    stars
FROM ranked_packages
ORDER BY stars DESC
LIMIT 8;
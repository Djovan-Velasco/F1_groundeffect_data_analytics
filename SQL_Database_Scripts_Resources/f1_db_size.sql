SELECT 
    table_schema AS `Database`, 
    ROUND(SUM(data_length + index_length) / 1024 / 1024, 2) AS `Size (MB)` 
FROM information_schema.TABLES 
WHERE table_schema = 'f1'
ORDER BY (data_length + index_length) DESC;

SELECT
    table_name,
    table_rows AS approx_rows,
    ROUND((data_length + index_length) / 1024 / 1024, 2) AS total_size_mb
FROM information_schema.TABLES
WHERE table_schema = 'f1'
ORDER BY (data_length + index_length) DESC;
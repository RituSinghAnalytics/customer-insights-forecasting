-- Run on a laptop with limited RAM: cap SQL Server memory to avoid Msg 802
USE master;
GO
EXEC sp_configure 'show advanced options', 1; RECONFIGURE;
EXEC sp_configure 'max server memory (MB)', 4096; RECONFIGURE;
GO

USE CustomerInsightsDB;
GO
CHECKPOINT;
GO

-- Key columns must be NOT NULL
ALTER TABLE dw.dim_date     ALTER COLUMN date_key     INT NOT NULL;
ALTER TABLE dw.dim_customer ALTER COLUMN customer_key INT NOT NULL;
ALTER TABLE dw.dim_product  ALTER COLUMN product_key  INT NOT NULL;
GO

-- Primary keys
ALTER TABLE dw.dim_date     ADD CONSTRAINT PK_dim_date     PRIMARY KEY (date_key);
ALTER TABLE dw.dim_customer ADD CONSTRAINT PK_dim_customer PRIMARY KEY (customer_key);
ALTER TABLE dw.dim_product  ADD CONSTRAINT PK_dim_product  PRIMARY KEY (product_key);
GO

-- Fact table primary key (single thread, sort in tempdb to reduce memory use)
ALTER TABLE dw.fact_orders
ADD CONSTRAINT PK_fact_orders PRIMARY KEY CLUSTERED (order_id)
WITH (MAXDOP = 1, SORT_IN_TEMPDB = ON);
GO

-- Foreign keys
ALTER TABLE dw.fact_orders ADD CONSTRAINT FK_fact_date     FOREIGN KEY (date_key)     REFERENCES dw.dim_date(date_key);
ALTER TABLE dw.fact_orders ADD CONSTRAINT FK_fact_customer FOREIGN KEY (customer_key) REFERENCES dw.dim_customer(customer_key);
ALTER TABLE dw.fact_orders ADD CONSTRAINT FK_fact_product  FOREIGN KEY (product_key)  REFERENCES dw.dim_product(product_key);
GO

-- Indexes
CREATE NONCLUSTERED INDEX IX_fact_date     ON dw.fact_orders(date_key)     INCLUDE (revenue, profit) WITH (MAXDOP = 1, SORT_IN_TEMPDB = ON);
CREATE NONCLUSTERED INDEX IX_fact_customer ON dw.fact_orders(customer_key) INCLUDE (date_key, revenue) WITH (MAXDOP = 1, SORT_IN_TEMPDB = ON);
CREATE NONCLUSTERED INDEX IX_fact_product  ON dw.fact_orders(product_key)  INCLUDE (revenue, profit) WITH (MAXDOP = 1, SORT_IN_TEMPDB = ON);
GO

-- Check
SELECT OBJECT_NAME(parent_object_id) AS table_name, name AS constraint_name, type_desc
FROM sys.objects
WHERE type IN ('PK','F') AND SCHEMA_NAME(schema_id) = 'dw'
ORDER BY table_name, type_desc;

SELECT OBJECT_NAME(object_id) AS table_name, name, type_desc
FROM sys.indexes
WHERE object_id = OBJECT_ID('dw.fact_orders') AND name IS NOT NULL;
GO
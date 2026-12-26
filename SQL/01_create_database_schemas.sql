-- Customer Insights & Forecasting (synthetic data)
-- Layers: raw (dirty data), stg (cleaned), dw (star schema)
CREATE DATABASE CustomerInsightsDB;
GO

USE CustomerInsightsDB;
GO

CREATE SCHEMA raw;
GO
CREATE SCHEMA stg;
GO
CREATE SCHEMA dw;
GO
-- =====================================================================
-- Coffee Shop project - MySQL stage
-- Requires MySQL 8.0+ (CTEs and window functions).
-- Run it from the folder that holds the 6 CSV files:  cd csv && mysql --local-infile=1 -u root -p < ../coffee_shop_mysql.sql
-- =====================================================================
CREATE DATABASE IF NOT EXISTS coffee_shop CHARACTER SET utf8mb4;
USE coffee_shop;
SET GLOBAL local_infile = 1;   -- also connect with: mysql --local-infile=1

DROP VIEW  IF EXISTS v_sales;
DROP TABLE IF EXISTS sales_transactions, store_monthly_costs, stores, cities, products, calendar;

CREATE TABLE cities (
  CityName VARCHAR(30) PRIMARY KEY, CityNameAr VARCHAR(30), CityID INT,
  GovernorateName VARCHAR(30), RegionName VARCHAR(30), RegionISO VARCHAR(10));
CREATE TABLE stores (
  StoreID VARCHAR(15) PRIMARY KEY, StoreName VARCHAR(40), CityName VARCHAR(30),
  StoreFormat VARCHAR(20), OpenDate DATE, SeatingCapacity INT,
  FOREIGN KEY (CityName) REFERENCES cities(CityName));
CREATE TABLE products (
  ProductID VARCHAR(15) PRIMARY KEY, ProductName VARCHAR(40), Category VARCHAR(30),
  ListPrice2025 DECIMAL(8,2), ListPrice2026 DECIMAL(8,2), UnitCost DECIMAL(8,2),
  Cost_Estimated_Flag TINYINT);
CREATE TABLE calendar (
  `Date` DATE PRIMARY KEY, `Year` INT, `Quarter` CHAR(2), MonthNo INT, MonthName CHAR(3),
  YearMonth CHAR(7), DayOfWeekNo INT, DayName CHAR(3), IsWeekend TINYINT, IsRamadan TINYINT,
  IsEidHoliday TINYINT, IsNationalDay TINYINT, IsFoundingDay TINYINT, IsSummerBreak TINYINT,
  IsWhiteFriday TINYINT, IsSalaryWeek TINYINT);
CREATE TABLE store_monthly_costs (
  StoreID VARCHAR(15), `Month` DATE, Rent DECIMAL(10,2), StaffCost DECIMAL(10,2),
  Utilities DECIMAL(10,2), Marketing DECIMAL(10,2), Headcount INT,
  PRIMARY KEY (StoreID, `Month`), FOREIGN KEY (StoreID) REFERENCES stores(StoreID),
  FOREIGN KEY (`Month`) REFERENCES calendar(`Date`));
CREATE TABLE sales_transactions (
  TransactionID VARCHAR(15), `LineNo` INT, TransactionDateTime DATETIME, StoreID VARCHAR(15),
  ProductID VARCHAR(15), TransactionType VARCHAR(10), Quantity INT, UnitPrice DECIMAL(8,2),
  DiscountPct DECIMAL(4,2), PaymentMethod VARCHAR(15), Channel VARCHAR(15), DQ05_Flag TINYINT,
  TransactionDate DATE, `Hour` TINYINT,
  PRIMARY KEY (TransactionID, `LineNo`),
  FOREIGN KEY (StoreID) REFERENCES stores(StoreID),
  FOREIGN KEY (ProductID) REFERENCES products(ProductID),
  FOREIGN KEY (TransactionDate) REFERENCES calendar(`Date`));

-- ---- load (file names are relative to the folder you run the script from) ----
LOAD DATA LOCAL INFILE 'cities.csv'              INTO TABLE cities              CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'stores.csv'              INTO TABLE stores              CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'products.csv'            INTO TABLE products            CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'calendar.csv'            INTO TABLE calendar            CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'store_monthly_costs.csv' INTO TABLE store_monthly_costs CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;
LOAD DATA LOCAL INFILE 'sales_transactions.csv' INTO TABLE sales_transactions CHARACTER SET utf8mb4 FIELDS TERMINATED BY ',' OPTIONALLY ENCLOSED BY '"' LINES TERMINATED BY '\n' IGNORE 1 LINES;

CREATE INDEX ix_sales_date  ON sales_transactions (TransactionDate);
CREATE INDEX ix_sales_store ON sales_transactions (StoreID);

-- ---- check the load: expected 3 / 5 / 32 / 730 / 101 / 355450 ----
SELECT 'cities' t, COUNT(*) n FROM cities UNION ALL SELECT 'stores', COUNT(*) FROM stores
UNION ALL SELECT 'products', COUNT(*) FROM products UNION ALL SELECT 'calendar', COUNT(*) FROM calendar
UNION ALL SELECT 'store_monthly_costs', COUNT(*) FROM store_monthly_costs
UNION ALL SELECT 'sales_transactions', COUNT(*) FROM sales_transactions;

-- ---- one enriched view: UnitPrice already includes VAT (15%), commission is 20% of ex-VAT delivery sales ----
CREATE VIEW v_sales AS
SELECT s.TransactionID, s.TransactionDate, YEAR(s.TransactionDate) yr, MONTH(s.TransactionDate) mth,
       s.`Hour` hr, s.StoreID, st.StoreName, st.CityName, s.ProductID, p.Category, s.TransactionType,
       s.Channel, s.PaymentMethod, s.Quantity,
       s.Quantity*s.UnitPrice*(1-s.DiscountPct)                AS net_sales,
       s.Quantity*s.UnitPrice*(1-s.DiscountPct)/1.15           AS net_ex_vat,
       s.Quantity*COALESCE(p.UnitCost,0)                       AS cogs,
       s.Quantity*s.UnitPrice*s.DiscountPct                    AS discount_cost,
       CASE WHEN s.Channel='Delivery App' THEN s.Quantity*s.UnitPrice*(1-s.DiscountPct)/1.15*0.20 ELSE 0 END AS commission
FROM sales_transactions s
JOIN stores st ON st.StoreID = s.StoreID
JOIN products p ON p.ProductID = s.ProductID;

-- =====================================================================
-- Q0. KPIs per year (compare with the answer key)
-- =====================================================================
WITH sales AS (
  SELECT yr, SUM(net_sales) net_sales, SUM(net_ex_vat) ex_vat, SUM(cogs) cogs, SUM(commission) com FROM v_sales GROUP BY yr),
costs AS (
  SELECT YEAR(`Month`) yr, SUM(Rent+StaffCost+Utilities+Marketing) opex FROM store_monthly_costs GROUP BY YEAR(`Month`))
SELECT s.yr, ROUND(s.net_sales) net_sales_incl_vat,
       ROUND((s.ex_vat-s.cogs-s.com)/s.ex_vat*100,1) gross_margin_pct,
       ROUND(s.ex_vat-s.cogs-s.com-c.opex) operating_profit,
       ROUND((s.ex_vat-s.cogs-s.com-c.opex)/s.ex_vat*100,1) op_margin_pct
FROM sales s JOIN costs c USING (yr) ORDER BY s.yr;

SELECT COUNT(DISTINCT TransactionID) transactions,
       ROUND(SUM(net_sales)/COUNT(DISTINCT TransactionID),2) avg_basket
FROM v_sales WHERE TransactionType='Sale';

-- =====================================================================
-- Q1. Are we growing? Jan-Oct 2026 vs Jan-Oct 2025, by store and by channel
-- =====================================================================
SELECT StoreName,
       ROUND(SUM(CASE WHEN yr=2025 THEN net_sales END)) y2025,
       ROUND(SUM(CASE WHEN yr=2026 THEN net_sales END)) y2026,
       ROUND(SUM(CASE WHEN yr=2026 THEN net_sales END) - COALESCE(SUM(CASE WHEN yr=2025 THEN net_sales END),0)) growth,
       ROUND(100*(SUM(CASE WHEN yr=2026 THEN net_sales END) - COALESCE(SUM(CASE WHEN yr=2025 THEN net_sales END),0))
             / (SELECT SUM(CASE WHEN yr=2026 THEN net_sales END) - SUM(CASE WHEN yr=2025 THEN net_sales END)
                FROM v_sales WHERE mth<=10 AND yr>=2025),1) share_of_growth_pct
FROM v_sales WHERE mth<=10 AND yr>=2025 GROUP BY StoreID, StoreName ORDER BY growth DESC;

SELECT Channel,
       ROUND(SUM(CASE WHEN yr=2025 THEN net_sales END)) y2025,
       ROUND(SUM(CASE WHEN yr=2026 THEN net_sales END)) y2026,
       ROUND(SUM(CASE WHEN yr=2026 THEN net_sales END)-SUM(CASE WHEN yr=2025 THEN net_sales END)) growth
FROM v_sales WHERE mth<=10 AND yr>=2025 GROUP BY Channel ORDER BY growth DESC;

-- =====================================================================
-- Q2. When are we busy? Transactions per trading day by hour, normal vs Ramadan
-- =====================================================================
WITH tx AS (
  SELECT DISTINCT s.TransactionID, s.TransactionDate, s.`Hour` hr, c.IsRamadan, c.DayName, c.DayOfWeekNo
  FROM sales_transactions s JOIN calendar c ON c.`Date`=s.TransactionDate WHERE s.TransactionType='Sale'),
days AS (SELECT IsRamadan, COUNT(DISTINCT TransactionDate) d FROM tx GROUP BY IsRamadan)
SELECT t.IsRamadan, t.hr, ROUND(COUNT(*)/d.d,1) tx_per_day
FROM tx t JOIN days d ON d.IsRamadan=t.IsRamadan
GROUP BY t.IsRamadan, t.hr, d.d ORDER BY t.IsRamadan, tx_per_day DESC;

-- hour x weekday heatmap data (normal days)
WITH tx AS (
  SELECT DISTINCT s.TransactionID, s.TransactionDate, s.`Hour` hr, c.DayName, c.DayOfWeekNo
  FROM sales_transactions s JOIN calendar c ON c.`Date`=s.TransactionDate
  WHERE s.TransactionType='Sale' AND c.IsRamadan=0),
dd AS (SELECT DayOfWeekNo, COUNT(DISTINCT TransactionDate) d FROM tx GROUP BY DayOfWeekNo)
SELECT t.DayOfWeekNo, t.DayName, t.hr, ROUND(COUNT(*)/dd.d,1) tx_per_day
FROM tx t JOIN dd ON dd.DayOfWeekNo=t.DayOfWeekNo GROUP BY t.DayOfWeekNo, t.DayName, t.hr, dd.d ORDER BY 1,3;

-- =====================================================================
-- Q3. Did the Jan-2026 price increase hurt transactions? (3 stores open the whole time)
-- =====================================================================
SELECT yr, COUNT(DISTINCT TransactionID) transactions, ROUND(SUM(net_sales)) net_sales,
       ROUND(SUM(net_sales)/COUNT(DISTINCT TransactionID),2) avg_basket
FROM v_sales
WHERE TransactionType='Sale' AND mth<=10 AND yr>=2025
  AND StoreID IN (SELECT StoreID FROM stores WHERE OpenDate < '2025-01-01')
GROUP BY yr;

SELECT yr, mth, COUNT(DISTINCT TransactionID) transactions
FROM v_sales
WHERE TransactionType='Sale' AND StoreID IN (SELECT StoreID FROM stores WHERE OpenDate < '2025-01-01')
  AND (yr, mth) IN ((2025,9),(2025,10),(2025,11),(2025,12),(2026,1),(2026,2),(2026,3))
GROUP BY yr, mth ORDER BY yr, mth;

-- =====================================================================
-- Q4. Do the two new stores pay for themselves? Monthly and cumulative operating profit
-- =====================================================================
WITH gp AS (
  SELECT StoreID, DATE_FORMAT(TransactionDate,'%Y-%m-01') m, SUM(net_ex_vat-cogs-commission) gross_profit
  FROM v_sales GROUP BY StoreID, DATE_FORMAT(TransactionDate,'%Y-%m-01')),
op AS (
  SELECT c.StoreID, c.`Month`, g.gross_profit, c.Rent+c.StaffCost+c.Utilities+c.Marketing opex,
         g.gross_profit-(c.Rent+c.StaffCost+c.Utilities+c.Marketing) op_profit
  FROM store_monthly_costs c JOIN gp g ON g.StoreID=c.StoreID AND g.m=c.`Month`)
SELECT StoreID, `Month`, ROUND(op_profit) op_profit,
       ROUND(SUM(op_profit) OVER (PARTITION BY StoreID ORDER BY `Month`)) cumulative_op_profit
FROM op WHERE StoreID IN (SELECT StoreID FROM stores WHERE OpenDate >= '2025-01-01')
ORDER BY StoreID, `Month`;

-- =====================================================================
-- Q5. Do delivery apps make money after the 20% commission?
-- =====================================================================
SELECT yr, Channel, ROUND(SUM(net_ex_vat)) sales_ex_vat, ROUND(SUM(commission)) commission,
       ROUND(SUM(net_ex_vat-cogs-commission)) gross_profit,
       ROUND(100*SUM(net_ex_vat-cogs-commission)/SUM(net_ex_vat),1) gross_margin_pct
FROM v_sales GROUP BY yr, Channel ORDER BY yr, gross_margin_pct DESC;

-- =====================================================================
-- Extra: subquery / window practice
-- =====================================================================
-- products priced above their category average (subquery)
SELECT p.Category, p.ProductName, p.ListPrice2026 FROM products p
WHERE p.ListPrice2026 > (SELECT AVG(p2.ListPrice2026) FROM products p2 WHERE p2.Category=p.Category)
ORDER BY p.Category, p.ListPrice2026 DESC;

-- best-selling product in every store (window function)
SELECT StoreName, ProductID, units FROM (
  SELECT StoreName, ProductID, SUM(Quantity) units,
         RANK() OVER (PARTITION BY StoreName ORDER BY SUM(Quantity) DESC) rk
  FROM v_sales WHERE TransactionType='Sale' GROUP BY StoreName, ProductID) r WHERE rk=1;

-- stores whose total sales are above the average store (subquery in HAVING)
SELECT StoreName, ROUND(SUM(net_sales)) total_sales FROM v_sales GROUP BY StoreID, StoreName
HAVING SUM(net_sales) > (SELECT AVG(t) FROM (SELECT SUM(net_sales) t FROM v_sales GROUP BY StoreID) x);

-- payment method share
SELECT PaymentMethod, COUNT(*) line_count, ROUND(100*COUNT(*)/SUM(COUNT(*)) OVER (),1) pct
FROM sales_transactions GROUP BY PaymentMethod ORDER BY line_count DESC;

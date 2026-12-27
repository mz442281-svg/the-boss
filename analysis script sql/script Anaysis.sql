-- Q1. Are we growing? Jan-Oct 2026 vs Jan-Oct 2025, by store and by channel
-- Q1 – Sales Growth Analysis
SELECT StoreName,
       ROUND(SUM(CASE WHEN yr=2025 THEN net_sales END)) y2025,
       ROUND(SUM(CASE WHEN yr=2026 THEN net_sales END)) y2026,
       ROUND(SUM(CASE WHEN yr=2026 THEN net_sales END) - COALESCE(SUM(CASE WHEN yr=2025 THEN net_sales END),0)) growth,
       ROUND(100*(SUM(CASE WHEN yr=2026 THEN net_sales END) - COALESCE(SUM(CASE WHEN yr=2025 THEN net_sales END),0))
             / (SELECT SUM(CASE WHEN yr=2026 THEN net_sales END) - SUM(CASE WHEN yr=2025 THEN net_sales END)
                FROM v_sales WHERE mth<=10 AND yr>=2025),1) share_of_growth_pct
FROM v_sales WHERE mth<=10 AND yr>=2025 GROUP BY StoreID, StoreName ORDER BY growth DESC;

-- Q2. When are we busy? Transactions per trading day by hour, normal vs Ramadan
-- Q2 – Hourly Sales Analysis
WITH tx AS (
  SELECT DISTINCT s.TransactionID, s.TransactionDate, s.`Hour` hr, c.IsRamadan, c.DayName, c.DayOfWeekNo
  FROM sales_transactions s JOIN calendar c ON c.`Date`=s.TransactionDate WHERE s.TransactionType='Sale'),
days AS (SELECT IsRamadan, COUNT(DISTINCT TransactionDate) d FROM tx GROUP BY IsRamadan)
SELECT t.IsRamadan, t.hr, ROUND(COUNT(*)/d.d,1) tx_per_day
FROM tx t JOIN days d ON d.IsRamadan=t.IsRamadan
GROUP BY t.IsRamadan, t.hr, d.d ORDER BY t.IsRamadan, tx_per_day DESC;

-- Q3. Did the Jan-2026 price increase hurt transactions? (3 stores open the whole time)
-- Q3 – Price Increase Impact
SELECT yr, COUNT(DISTINCT TransactionID) transactions, ROUND(SUM(net_sales)) net_sales,
       ROUND(SUM(net_sales)/COUNT(DISTINCT TransactionID),2) avg_basket
FROM v_sales
WHERE TransactionType='Sale' AND mth<=10 AND yr>=2025
  AND StoreID IN (SELECT StoreID FROM stores WHERE OpenDate < '2025-01-01')
GROUP BY yr;

-- Q4. Do the two new stores pay for themselves? Monthly and cumulative operating profit
-- Q4 – New Stores Payback Analysis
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

-- Q5. Do delivery apps make money after the 20% commission?
-- Q5 – Delivery Profitability Analysis
SELECT yr, Channel, ROUND(SUM(net_ex_vat)) sales_ex_vat, ROUND(SUM(commission)) commission,
       ROUND(SUM(net_ex_vat-cogs-commission)) gross_profit,
       ROUND(100*SUM(net_ex_vat-cogs-commission)/SUM(net_ex_vat),1) gross_margin_pct
FROM v_sales GROUP BY yr, Channel ORDER BY yr, gross_margin_pct DESC;

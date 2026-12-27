USE coffee_shop;

SELECT DATABASE();

SHOW TABLES LIKE 'sales_transactions';
#-DQ02 – Inconsistent Payment Methods
SET SQL_SAFE_UPDATES = 0;
UPDATE coffee_shop.sales_transactions
SET PaymentMethod =
    CASE
        WHEN UPPER(TRIM(PaymentMethod)) = 'MADA'
            THEN 'Mada'

        WHEN UPPER(REPLACE(TRIM(PaymentMethod), ' ', '')) = 'APPLEPAY'
            THEN 'Apple Pay'

        WHEN UPPER(TRIM(PaymentMethod))
            IN ('CREDIT CARD', 'CC', 'CARD')
            THEN 'Credit Card'

        WHEN UPPER(TRIM(PaymentMethod)) = 'CASH'
            THEN 'Cash'

        WHEN UPPER(TRIM(PaymentMethod)) = 'DELIVERY APP'
            THEN 'Delivery App'

        ELSE PaymentMethod
    END;
    SET SQL_SAFE_UPDATES = 1;
# sure
SELECT
    PaymentMethod,
    COUNT(*) AS Total
FROM sales_transactions
GROUP BY PaymentMethod
ORDER BY Total DESC;
#DQ03 – Missing Payment Methods
UPDATE sales_transactions
SET PaymentMethod = 'Unknown'
WHERE PaymentMethod IS NULL
   OR TRIM(PaymentMethod) = '';
   #DQ06 – Unknown Store IDs
   SELECT *
FROM wrk_sales_transactions_20261219
WHERE StoreID = 'STR-TEST'
  AND UnitPrice = 0;
  #كود استبعاد السجلات:
  DELETE FROM wrk_sales_transactions_20261219
WHERE StoreID = 'STR-TEST'
  AND UnitPrice = 0;
  #DQ07 – Unknown Product IDs
  UPDATE wrk_sales_transactions_20261219
SET ProductID =
    CASE
        WHEN LOWER(TRIM(ProductID)) = 'prd-004'
            THEN 'PRD-004'

        WHEN ProductID IN ('PRD-099', 'PRD-100')
            THEN 'PRD-UNKNOWN'

        ELSE ProductID
    END;
    #DQ13 – Duplicate Transactions
    SELECT
    TransactionID,
    LineNo,
    COUNT(*) AS DuplicateCount
FROM wrk_sales_transactions_20261219
GROUP BY
    TransactionID,
    LineNo
HAVING COUNT(*) > 1;
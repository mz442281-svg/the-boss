SELECT
    StoreID,
    UnitPrice,
    COUNT(*) AS Records_Count
FROM wrk_sales_transactions_20261219
WHERE StoreID = 'STR-TEST'
GROUP BY StoreID, UnitPrice;
SELECT
    (SELECT COUNT(*)
     FROM wrk_sales_transactions_20261219
     WHERE StoreID = 'STR-TEST'
       AND UnitPrice = 0) AS STR_TEST_In_Working,

    (SELECT COUNT(*)
     FROM audit_dq06_unknown_stores_20261219) AS DQ06_Audit_Count,

    (SELECT COUNT(*)
     FROM vw_sales_transactions_for_pq
     WHERE StoreID = 'STR-TEST') AS STR_TEST_In_View;
     SELECT
    (SELECT COUNT(*)
     FROM vw_sales_transactions_for_pq) AS View_Rows,

    (SELECT COUNT(*)
     FROM wrk_sales_transactions_20261219) AS Working_Rows,

    (SELECT COUNT(*)
     FROM audit_dq13_duplicate_transactions_20261219) AS DQ13_Audit_Rows,

    (SELECT COUNT(*)
     FROM dim_stores) AS Store_Rows,

    (SELECT COUNT(DISTINCT StoreID)
     FROM dim_stores) AS Distinct_Stores;
     
     SELECT
    COUNT(*) AS Duplicate_Groups,
    SUM(Duplicate_Count - 1) AS Duplicate_Extra_Rows
FROM (
    SELECT
        TransactionID,
        LineNo,
        COUNT(*) AS Duplicate_Count
    FROM vw_sales_transactions_for_pq
    GROUP BY TransactionID, LineNo
    HAVING COUNT(*) > 1
) AS Duplicates;

WITH Ranked AS (
    SELECT
        StagingRowID,
        TransactionID,
        LineNo,
        ROW_NUMBER() OVER (
            PARTITION BY TransactionID, LineNo
            ORDER BY StagingRowID
        ) AS rn
    FROM wrk_sales_transactions_20261219
),
CurrentDuplicates AS (
    SELECT StagingRowID
    FROM Ranked
    WHERE rn > 1
)
SELECT
    (SELECT COUNT(*)
     FROM CurrentDuplicates) AS Current_Duplicate_Extras,

    (SELECT COUNT(*)
     FROM audit_dq13_duplicate_transactions_20261219) AS Audit_Rows,

    (SELECT COUNT(*)
     FROM CurrentDuplicates d
     INNER JOIN audit_dq13_duplicate_transactions_20261219 a
       ON a.StagingRowID = d.StagingRowID) AS Matched_Audit_Rows,

    (SELECT COUNT(*)
     FROM audit_dq13_duplicate_transactions_20261219 a
     INNER JOIN wrk_sales_transactions_20261219 w
       ON a.StagingRowID = w.StagingRowID) AS Audit_Rows_Still_In_Working;
       
       START TRANSACTION;

DELETE w
FROM wrk_sales_transactions_20261219 AS w
INNER JOIN audit_dq13_duplicate_transactions_20261219 AS a
    ON w.StagingRowID = a.StagingRowID;

SET @deleted_rows = ROW_COUNT();

SELECT
    @deleted_rows AS Deleted_Rows,

    (SELECT COUNT(*)
     FROM wrk_sales_transactions_20261219) AS Working_Rows,

    (SELECT COUNT(*)
     FROM audit_dq13_duplicate_transactions_20261219) AS Audit_Rows,

    (SELECT COUNT(*)
     FROM vw_sales_transactions_for_pq) AS View_Rows;
     
     COMMIT;
     
     SELECT
    COUNT(*) AS Duplicate_Groups,
    COALESCE(SUM(Duplicate_Count - 1), 0) AS Duplicate_Extra_Rows
FROM (
    SELECT
        TransactionID,
        LineNo,
        COUNT(*) AS Duplicate_Count
    FROM vw_sales_transactions_for_pq
    GROUP BY TransactionID, LineNo
    HAVING COUNT(*) > 1
) AS Duplicates;
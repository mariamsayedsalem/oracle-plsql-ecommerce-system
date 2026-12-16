-- CHECK CURRENT USER
SELECT
    USER,
    SYS_CONTEXT('USERENV','CON_NAME') AS CON_NAME
FROM DUAL;

-- TEST SELECT PRIVILEGES
SELECT * FROM USER1.Products;

SELECT * FROM USER1.Customers;

SELECT * FROM USER1.Orders;

-- INSERT 5 VALID ORDERS
INSERT INTO USER1.Orders (
    OrderID,
    ProductID,
    CustomerID,
    OrderDate,
    Quantity,
    Total,
    Status
)
VALUES (
    USER1.ORDERS_SEQ.NEXTVAL,
    1, 1, SYSDATE, 1, 25000, 'PLACED'
);

INSERT INTO USER1.Orders (
    OrderID,
    ProductID,
    CustomerID,
    OrderDate,
    Quantity,
    Total,
    Status
)
VALUES (
    USER1.ORDERS_SEQ.NEXTVAL,
    2, 2, SYSDATE, 2, 30000, 'SHIPPED'
);

INSERT INTO USER1.Orders (
    OrderID,
    ProductID,
    CustomerID,
    OrderDate,
    Quantity,
    Total,
    Status
)
VALUES (
    USER1.ORDERS_SEQ.NEXTVAL,
    3, 3, SYSDATE, 2, 2400, 'DELIVERED'
);

INSERT INTO USER1.Orders (
    OrderID,
    ProductID,
    CustomerID,
    OrderDate,
    Quantity,
    Total,
    Status
)
VALUES (
    USER1.ORDERS_SEQ.NEXTVAL,
    4, 4, SYSDATE, 3, 9000, 'PLACED'
);

INSERT INTO USER1.Orders (
    OrderID,
    ProductID,
    CustomerID,
    OrderDate,
    Quantity,
    Total,
    Status
)
VALUES (
    USER1.ORDERS_SEQ.NEXTVAL,
    5, 5, SYSDATE, 5, 4000, 'DELIVERED'
);

COMMIT;

-- VERIFY INSERTED ORDERS
SELECT *
FROM USER1.Orders
ORDER BY OrderID;

-- VERIFY TOTAL ORDERS
SELECT COUNT(*) AS TOTAL_ORDERS
FROM USER1.Orders;


-- blocking 
UPDATE USER1.Orders SET Status = 'CANCELLED' WHERE OrderID = 3;
commit ;

-- deadlock 
UPDATE USER1.Products SET StockQuantity = StockQuantity WHERE ProductID = 5;

-- s2
UPDATE USER1.Orders SET Status = 'CANCELLED' WHERE OrderID = 4;
ROLLBACK;

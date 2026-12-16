--PRODUCTS TABLE
CREATE TABLE Products (
    ProductID NUMBER PRIMARY KEY,
    Name VARCHAR2(100) NOT NULL,
    Category VARCHAR2(50) NOT NULL,
    Price NUMBER(10,2) NOT NULL,
    StockQuantity NUMBER NOT NULL,
    CONSTRAINT CHK_Product_Price CHECK (Price > 0),
    CONSTRAINT CHK_Product_Stock CHECK (StockQuantity >= 0)
);

-- CUSTOMERS TABLE
CREATE TABLE Customers (
    CustomerID NUMBER PRIMARY KEY,
    Name VARCHAR2(100) NOT NULL,
    Phone VARCHAR2(20) NOT NULL UNIQUE
);

-- ORDERS TABLE
CREATE TABLE Orders (
    OrderID NUMBER PRIMARY KEY,
    ProductID NUMBER NOT NULL,
    CustomerID NUMBER NOT NULL,
    OrderDate DATE DEFAULT SYSDATE NOT NULL,
    Quantity NUMBER NOT NULL,
    Total NUMBER(10,2) NOT NULL,
    Status VARCHAR2(20) DEFAULT 'PLACED' NOT NULL,

    CONSTRAINT FK_Orders_Products
    FOREIGN KEY (ProductID)
    REFERENCES Products(ProductID),

    CONSTRAINT FK_Orders_Customers
    FOREIGN KEY (CustomerID)
    REFERENCES Customers(CustomerID),

    CONSTRAINT CHK_Orders_Quantity
    CHECK (Quantity > 0),

    CONSTRAINT CHK_Orders_Total
    CHECK (Total > 0),

    CONSTRAINT CHK_Orders_Status
    CHECK (Status IN (
        'PLACED',
        'SHIPPED',
        'DELIVERED',
        'CANCELLED'
    ))
);

-- ORDERS LOG TABLE
CREATE TABLE Orders_LOG (
    LogID NUMBER PRIMARY KEY,
    OrderID NUMBER NOT NULL,
    ActionType VARCHAR2(10) NOT NULL,
    ActionTime TIMESTAMP DEFAULT SYSTIMESTAMP,

    CONSTRAINT CHK_Log_Action
    CHECK (ActionType IN ('INSERT', 'UPDATE'))
);

-- SEQUENCES
CREATE SEQUENCE PRODUCTS_SEQ
START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE SEQUENCE CUSTOMERS_SEQ
START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE SEQUENCE ORDERS_SEQ
START WITH 1 INCREMENT BY 1 NOCACHE;

CREATE SEQUENCE ORDERS_LOG_SEQ
START WITH 1 INCREMENT BY 1 NOCACHE;

-- SAMPLE PRODUCTS
INSERT INTO Products
VALUES (PRODUCTS_SEQ.NEXTVAL, 'Laptop', 'Electronics', 25000, 10);

INSERT INTO Products
VALUES (PRODUCTS_SEQ.NEXTVAL, 'Phone', 'Electronics', 15000, 20);

INSERT INTO Products
VALUES (PRODUCTS_SEQ.NEXTVAL, 'Chair', 'Furniture', 1200, 15);

INSERT INTO Products
VALUES (PRODUCTS_SEQ.NEXTVAL, 'Desk', 'Furniture', 3000, 8);

INSERT INTO Products
VALUES (PRODUCTS_SEQ.NEXTVAL, 'Headphones', 'Electronics', 800, 25);

-- SAMPLE CUSTOMERS
INSERT INTO Customers
VALUES (CUSTOMERS_SEQ.NEXTVAL, 'Ahmed Ali', '01011111111');

INSERT INTO Customers
VALUES (CUSTOMERS_SEQ.NEXTVAL, 'Mohamed Hassan', '01022222222');

INSERT INTO Customers
VALUES (CUSTOMERS_SEQ.NEXTVAL, 'Sara Ahmed', '01033333333');

INSERT INTO Customers
VALUES (CUSTOMERS_SEQ.NEXTVAL, 'Omar Mahmoud', '01044444444');

INSERT INTO Customers
VALUES (CUSTOMERS_SEQ.NEXTVAL, 'Mona Samir', '01055555555');

COMMIT;

-- VERIFY TABLES AND DATA
SELECT * FROM Products;
SELECT * FROM Customers;

SELECT TABLE_NAME
FROM USER_TABLES
ORDER BY TABLE_NAME;

SELECT SEQUENCE_NAME
FROM USER_SEQUENCES
ORDER BY SEQUENCE_NAME;

SELECT
    CONSTRAINT_NAME,
    TABLE_NAME,
    CONSTRAINT_TYPE,
    STATUS
FROM USER_CONSTRAINTS
WHERE TABLE_NAME IN (
    'PRODUCTS',
    'CUSTOMERS',
    'ORDERS',
    'ORDERS_LOG'
)
ORDER BY TABLE_NAME, CONSTRAINT_NAME;

SELECT 'PRODUCTS' AS TABLE_NAME, COUNT(*) AS TOTAL
FROM PRODUCTS
UNION ALL
SELECT 'CUSTOMERS', COUNT(*)
FROM CUSTOMERS
UNION ALL
SELECT 'ORDERS', COUNT(*)
FROM ORDERS
UNION ALL
SELECT 'ORDERS_LOG', COUNT(*)
FROM ORDERS_LOG;

-- PART A: GRANT SESSION TO USER2
GRANT CREATE SESSION TO USER2;

-- OBJECT PRIVILEGES
GRANT SELECT ON Products TO USER2 WITH GRANT OPTION;
GRANT SELECT ON Customers TO USER2;
GRANT SELECT ON Orders TO USER2;
GRANT SELECT ON Orders_LOG TO USER2;

GRANT INSERT, UPDATE ON Orders TO USER2;
GRANT UPDATE ON Products TO USER2;

GRANT SELECT ON Orders_SEQ TO USER2;

-- VERIFY OBJECT PRIVILEGES
SELECT
    GRANTEE,
    TABLE_NAME,
    PRIVILEGE,
    GRANTABLE
FROM USER_TAB_PRIVS_MADE
WHERE GRANTEE = 'USER2'
ORDER BY TABLE_NAME, PRIVILEGE;

-- VERIFY ADMIN OPTION
SELECT
    PRIVILEGE,
    ADMIN_OPTION
FROM USER_SYS_PRIVS
WHERE PRIVILEGE = 'CREATE SESSION';

-- TRIGGER
CREATE OR REPLACE TRIGGER TRG_ORDERS_LOG
AFTER INSERT OR UPDATE ON ORDERS
FOR EACH ROW
BEGIN
    IF INSERTING THEN
        INSERT INTO ORDERS_LOG
        (LogID, OrderID, ActionType, ActionTime)
        VALUES
        (ORDERS_LOG_SEQ.NEXTVAL, :NEW.OrderID, 'INSERT', SYSTIMESTAMP);

    ELSIF UPDATING THEN
        INSERT INTO ORDERS_LOG
        (LogID, OrderID, ActionType, ActionTime)
        VALUES
        (ORDERS_LOG_SEQ.NEXTVAL, :NEW.OrderID, 'UPDATE', SYSTIMESTAMP);
    END IF;
END;
/

SELECT TRIGGER_NAME, STATUS
FROM USER_TRIGGERS
WHERE TRIGGER_NAME = 'TRG_ORDERS_LOG';

DECLARE
    V_ORDER_ID NUMBER;
BEGIN
    INSERT INTO ORDERS (
        OrderID,
        ProductID,
        CustomerID,
        OrderDate,
        Quantity,
        Total,
        Status
    )
    VALUES (
        ORDERS_SEQ.NEXTVAL,
        1,
        1,
        SYSDATE,
        1,
        25000,
        'PLACED'
    )
    RETURNING OrderID INTO V_ORDER_ID;

    UPDATE ORDERS
    SET Status = 'SHIPPED'
    WHERE OrderID = V_ORDER_ID;

    COMMIT;
END;
/

SELECT
    LogID,
    OrderID,
    ActionType,
    ActionTime
FROM ORDERS_LOG
ORDER BY LogID;

-- PROCEDURE
CREATE OR REPLACE PROCEDURE PLACE_ORDER (
    P_product_id  IN NUMBER,
    P_customer_id IN NUMBER,
    P_quantity    IN NUMBER
)
IS
    V_price NUMBER;
    V_stock NUMBER;
BEGIN
    SELECT Price, StockQuantity
    INTO v_price, v_stock
    FROM Products
    WHERE ProductID = p_product_id
    FOR UPDATE;

    IF v_stock < p_quantity THEN
        RAISE_APPLICATION_ERROR(
            -20001,
            'Not enough stock available'
        );
    END IF;

    UPDATE Products
    SET StockQuantity = StockQuantity - p_quantity
    WHERE ProductID = p_product_id;

    INSERT INTO Orders (
        OrderID, ProductID, CustomerID,
        OrderDate, Quantity, Total, Status
    )
    VALUES (
        ORDERS_SEQ.NEXTVAL,
        P_product_id,
        P_customer_id,
        SYSDATE,
        P_quantity,
        P_quantity * v_price,
        'PLACED'
    );

    DBMS_OUTPUT.PUT_LINE('Order placed successfully!');

END;
/

--try to make right order
SET SERVEROUTPUT ON;

BEGIN
    PLACE_ORDER(1, 1, 2);
    COMMIT;
END;
/

--check if order stored
SELECT * FROM Orders
ORDER BY OrderID DESC;

--try to make order for insufficient quantity
BEGIN
    PLACE_ORDER(1, 1, 999);
EXCEPTION
    WHEN OTHERS THEN
        DBMS_OUTPUT.PUT_LINE(SQLERRM);
END;
/

--check it is not stored
SELECT ProductID, Name, StockQuantity
FROM Products
WHERE ProductID = 1;

-- FUNCTION 1: AVERAGE ORDER TOTAL BY PRODUCT CATEGORY
CREATE OR REPLACE FUNCTION GET_AVG_ORDER_TOTAL (
    P_CATEGORY IN VARCHAR2
) RETURN NUMBER IS
    V_AVG_TOTAL NUMBER;
BEGIN
    SELECT NVL(AVG(O.Total), 0)
    INTO V_AVG_TOTAL
    FROM Orders O
    JOIN Products P ON O.ProductID = P.ProductID
    WHERE UPPER(P.Category) = UPPER(P_CATEGORY)
      AND O.Status <> 'CANCELLED';

    RETURN ROUND(V_AVG_TOTAL, 2);
END;
/

-- FUNCTION 2: TOTAL SPENDING FOR A GIVEN CUSTOMER
CREATE OR REPLACE FUNCTION GET_CUSTOMER_SPENDING (
    P_CUSTOMER_ID IN NUMBER
) RETURN NUMBER IS
    V_TOTAL_SPENDING NUMBER;
BEGIN
    SELECT NVL(SUM(Total), 0)
    INTO V_TOTAL_SPENDING
    FROM Orders
    WHERE CustomerID = P_CUSTOMER_ID
      AND Status <> 'CANCELLED';

    RETURN V_TOTAL_SPENDING;
END;
/

-- FUNCTION 3: BEST-SELLING PRODUCT BY TOTAL QUANTITY ORDERED
CREATE OR REPLACE FUNCTION GET_BEST_SELLING_PRODUCT
RETURN VARCHAR2 IS
    V_PRODUCT_NAME Products.Name%TYPE;
BEGIN
    SELECT Name
    INTO V_PRODUCT_NAME
    FROM (
        SELECT P.Name
        FROM Products P
        JOIN Orders O ON P.ProductID = O.ProductID
        WHERE O.Status <> 'CANCELLED'
        GROUP BY P.ProductID, P.Name
        ORDER BY SUM(O.Quantity) DESC, P.ProductID ASC
    )
    WHERE ROWNUM = 1;

    RETURN V_PRODUCT_NAME;
EXCEPTION
    WHEN NO_DATA_FOUND THEN
        RETURN 'No Orders Found';
END;
/

-- VERIFY FUNCTIONS CREATION
SELECT
    OBJECT_NAME,
    OBJECT_TYPE,
    STATUS
FROM USER_OBJECTS
WHERE OBJECT_TYPE = 'FUNCTION'
ORDER BY OBJECT_NAME;

-- TEST FUNCTION 1: AVERAGE ORDER TOTAL
SELECT GET_AVG_ORDER_TOTAL('Electronics') AS AVG_ELECTRONICS_ORDERS
FROM DUAL;

SELECT GET_AVG_ORDER_TOTAL('NonExistentCategory') AS AVG_EMPTY_CATEGORY
FROM DUAL;

-- TEST FUNCTION 2: CUSTOMER TOTAL SPENDING
SELECT GET_CUSTOMER_SPENDING(1) AS CUSTOMER_1_SPENDING
FROM DUAL;

SELECT GET_CUSTOMER_SPENDING(999) AS NON_EXISTENT_CUSTOMER
FROM DUAL;

-- TEST FUNCTION 3: BEST-SELLING PRODUCT
SELECT GET_BEST_SELLING_PRODUCT() AS BEST_SELLING_PRODUCT
FROM DUAL;

--view 1: V_ORDERS_DETAILS 
CREATE OR REPLACE VIEW V_ORDERS_DETAILS AS
SELECT
    O.OrderID,
    C.Name AS Customer_Name,
    P.Name AS Product_Name,
    P.Category,
    O.OrderDate,
    O.Quantity,
    O.Total,
    O.Status
FROM ORDERS O
JOIN CUSTOMERS C
    ON O.CustomerID = C.CustomerID
JOIN PRODUCTS P
    ON O.ProductID = P.ProductID;

--view 2: V_ORDERS_SUMMARY
CREATE OR REPLACE VIEW V_ORDERS_SUMMARY AS
SELECT
    P.Category,
    COUNT(O.OrderID) AS Number_Of_Orders,
    NVL(SUM(O.Total), 0) AS Total_Revenue
FROM PRODUCTS P
LEFT JOIN ORDERS O
    ON P.ProductID = O.ProductID
GROUP BY P.Category;

--view1
SELECT *
FROM V_ORDERS_DETAILS
ORDER BY OrderID;

--vIEW 2
SELECT *
FROM V_ORDERS_SUMMARY
ORDER BY Category;

-- LOW STOCK QUERY
SELECT
    P.ProductID,
    P.Name AS Product_Name,
    P.Category,
    P.StockQuantity,
    COUNT(
        CASE
            WHEN O.Status <> 'CANCELLED'
            THEN O.OrderID
        END
    ) AS Number_Of_Orders,
    NVL(
        SUM(
            CASE
                WHEN O.Status <> 'CANCELLED'
                THEN O.Quantity
                ELSE 0
            END
        ), 0
    ) AS Total_Quantity_Sold
FROM Products P
LEFT JOIN Orders O
ON P.ProductID = O.ProductID
GROUP BY
    P.ProductID,
    P.Name,
    P.Category,
    P.StockQuantity
HAVING P.StockQuantity < 10
ORDER BY P.StockQuantity ASC;

-- REPORTING BLOCK
SET SERVEROUTPUT ON;

BEGIN
    FOR R IN (
        SELECT
            O.OrderID AS Order_ID,
            C.Name AS Customer_Name,
            P.Name AS Product_Name,
            P.Category AS Category,
            O.OrderDate AS Order_Date,
            O.Quantity AS Quantity,
            O.Total AS Total,
            O.Status AS Status
        FROM ORDERS O
        JOIN CUSTOMERS C
            ON O.CustomerID = C.CustomerID
        JOIN PRODUCTS P
            ON O.ProductID = P.ProductID
        ORDER BY O.OrderID
    )
    LOOP
        DBMS_OUTPUT.PUT_LINE('Order ID: ' || R.Order_ID);
        DBMS_OUTPUT.PUT_LINE('Customer Name: ' || R.Customer_Name);
        DBMS_OUTPUT.PUT_LINE('Product Name: ' || R.Product_Name);
        DBMS_OUTPUT.PUT_LINE('Category: ' || R.Category);
        DBMS_OUTPUT.PUT_LINE(
            'Order Date: ' ||
            TO_CHAR(R.Order_Date, 'DD-MON-YYYY HH:MI AM')
        );
        DBMS_OUTPUT.PUT_LINE('Quantity: ' || R.Quantity);
        DBMS_OUTPUT.PUT_LINE('Total: ' || R.Total);

        IF R.Status = 'PLACED' THEN
            DBMS_OUTPUT.PUT_LINE('Status: Order Placed');

        ELSIF R.Status = 'SHIPPED' THEN
            DBMS_OUTPUT.PUT_LINE('Status: Order Shipped');

        ELSIF R.Status = 'DELIVERED' THEN
            DBMS_OUTPUT.PUT_LINE('Status: Order Delivered');

        ELSIF R.Status = 'CANCELLED' THEN
            DBMS_OUTPUT.PUT_LINE('Status: Order Cancelled');

        ELSE
            DBMS_OUTPUT.PUT_LINE('Status: Unknown');
        END IF;

        DBMS_OUTPUT.PUT_LINE('----------------------------------');
    END LOOP;
END;
/

-- blocking 
UPDATE Orders SET Status = 'SHIPPED' WHERE OrderID = 3;
 
-- solve blocking 
commit; 


-- deadlock 
UPDATE Orders SET Status = 'SHIPPED' WHERE OrderID = 4;

-- s2
UPDATE Products SET StockQuantity = StockQuantity WHERE ProductID = 5;
ROLLBACK;

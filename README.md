# 🛒 Oracle E-Commerce Database System

A complete, production-style relational database administration and PL/SQL programming project built on **Oracle Database** (Multitenant PDB architecture)[cite: 1, 5]. This project implements a multi-user E-Commerce backend featuring role-based access control (RBAC), automated inventory and order processing, auditing triggers, reporting views, and concurrency control demonstrations (blocking and deadlock scenarios)[cite: 1, 3, 4, 5, 6].

---

## 📋 Table of Contents
- [Overview](#-overview)
- [Database Schema](#-database-schema)
- [Architecture & Security Model (RBAC)](#-architecture--security-model-rbac)
- [Key Features & PL/SQL Components](#-key-features--plsql-components)
- [Concurrency Control Demonstrations](#-concurrency-control-demonstrations)
- [Execution Flow](#-execution-flow)
- [Tech Stack](#-tech-stack)

---

## 🔍 Overview
The system manages products, customers, and orders for an e-commerce platform while enforcing strict data integrity, automated stock validation, and row-level audit logging[cite: 2, 3, 5, 6]. It simulates a real-world enterprise database environment with separated administrative, schema-owner, and data-entry responsibilities[cite: 1, 2, 5].

---

## 🗄️ Database Schema

The database is deployed inside an Oracle Pluggable Database (`PDB`)[cite: 1] and consists of three core tables plus an audit log table[cite: 3, 5, 6]:

### 1. `PRODUCTS` (Reference Table)
| Column | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `ProductID` | `NUMBER` | `PRIMARY KEY` (Sequence/Identity) | Unique product identifier |
| `Name` | `VARCHAR2` | `NOT NULL` | Product name |
| `Category` | `VARCHAR2` | `NOT NULL` | Product category |
| `Price` | `NUMBER(10,2)` | `NOT NULL`, `CHECK (Price > 0)` | Unit price |
| `StockQuantity` | `NUMBER` | `NOT NULL`, `CHECK (StockQuantity >= 0)` | Available inventory count |

### 2. `CUSTOMERS` (Reference Table)
| Column | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `CustomerID` | `NUMBER` | `PRIMARY KEY` (Sequence/Identity) | Unique customer identifier |
| `Name` | `VARCHAR2` | `NOT NULL` | Customer full name |
| `Phone` | `VARCHAR2` | `UNIQUE`, `NOT NULL` | Contact phone number |

### 3. `ORDERS` (Transaction Table)
| Column | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `OrderID` | `NUMBER` | `PRIMARY KEY` (Sequence/Identity) | Unique order identifier |
| `ProductID` | `NUMBER` | `FOREIGN KEY` $\rightarrow$ `PRODUCTS` | Ordered product reference |
| `CustomerID` | `NUMBER` | `FOREIGN KEY` $\rightarrow$ `CUSTOMERS` | Ordering customer reference |
| `OrderDate` | `DATE` | `DEFAULT SYSDATE`, `NOT NULL` | Timestamp of order placement |
| `Quantity` | `NUMBER` | `NOT NULL`, `CHECK (Quantity > 0)` | Units ordered |
| `Total` | `NUMBER(10,2)` | `NOT NULL`, `CHECK (Total > 0)` | Calculated as `Quantity * Price` |
| `Status` | `VARCHAR2` | `CHECK (Status IN ('PLACED', 'SHIPPED', 'DELIVERED', 'CANCELLED'))` | Current order lifecycle state |

### 4. `ORDERS_LOG` (Audit Table)
| Column | Data Type | Constraints | Description |
| :--- | :--- | :--- | :--- |
| `LogID` | `NUMBER` | `PRIMARY KEY` | Unique audit entry ID |
| `OrderID` | `NUMBER` | `NOT NULL` | Affected order ID |
| `ActionType` | `VARCHAR2` | `CHECK (ActionType IN ('INSERT', 'UPDATE'))` | DML operation performed |
| `ActionTime` | `TIMESTAMP` | `DEFAULT SYSTIMESTAMP` | Exact time of modification |

> **Note:** All `CANCELLED` orders are automatically excluded from analytical functions and revenue calculations[cite: 2, 5].

---

## 🔐 Architecture & Security Model (RBAC)

To enforce the Principle of Least Privilege, database operations are split across three distinct user tiers[cite: 1, 2, 5]:

1. **`DBA` (`SYS` / `SYSTEM` / PDB Admin)**[cite: 1]
   - Creates `MANAGER_USER` and `MANAGER_ROLE`[cite: 1].
   - Grants system privileges (`CREATE SESSION`, `CREATE USER`, `ALTER USER`, `GRANT ANY PRIVILEGE`) and `SELECT` on `SYS.V_$SESSION` to the role[cite: 1].
2. **`MANAGER_USER` (Database Administrator)**[cite: 1]
   - Creates `USER1` (Schema Owner) and `USER2` (Data Entry Operator)[cite: 1].
   - Grants direct system privileges (`WITH ADMIN OPTION` for `CREATE SESSION`) and tablespace quotas to `USER1` so PL/SQL objects compile cleanly[cite: 1].
   - Performs user lifecycle management (`ALTER USER`) and monitors active sessions via `V$SESSION` and `SYS_CONTEXT`[cite: 1, 2, 5].
3. **`USER1` (Application & Schema Owner)**[cite: 1]
   - Owns all tables, sequences, views, functions, stored procedures, and triggers[cite: 1, 3].
   - Populates initial reference data (`PRODUCTS`, `CUSTOMERS`) and delegates granular object privileges (`SELECT`, `INSERT`, `UPDATE`, `EXECUTE`, and `WITH GRANT OPTION`) to `USER2`[cite: 1, 2, 5].
4. **`USER2` (Data Entry & Application User)**[cite: 1, 5]
   - Executes transactional inserts/updates and invokes stored procedures without direct access to underlying audit logs or DDL structures[cite: 2, 3, 5].

---

## ⚙️ Key Features & PL/SQL Components

### 📊 Stored Functions
All analytical functions ignore `CANCELLED` orders and handle empty result sets gracefully using `NVL`[cite: 3, 5]:
- **`GET_AVG_ORDER_TOTAL(p_category)`**: Returns the average order total (`NUMBER`) for a specified product category[cite: 3, 5].
- **`GET_CUSTOMER_SPENDING(p_customer_id)`**: Returns the total expenditure (`NUMBER`) for a given customer[cite: 3, 5].
- **`GET_BEST_SELLING_PRODUCT()`**: Returns the name (`VARCHAR2`) of the product with the highest total quantity sold (ties broken by the smallest `ProductID`)[cite: 3, 5].

### 🔄 Stored Procedure
- **`PLACE_ORDER(p_product_id, p_customer_id, p_quantity)`**:
  - Validates stock availability; raises custom exception **`ORA-20001`** if `StockQuantity < p_quantity`[cite: 3, 5].
  - Automatically calculates `Total = p_quantity * Price`, inserts the new record with status `'PLACED'`, and decrements `StockQuantity` atomically[cite: 5].

### 📑 Reporting & Analytical Queries
- **Cursor `FOR` Loop Report**: Iterates through joined `ORDERS`, `CUSTOMERS`, and `PRODUCTS` records and uses conditional `IF / ELSIF` logic to display custom status labels for `PLACED`, `SHIPPED`, `DELIVERED`, and `CANCELLED` orders[cite: 3, 5].
- **Low-Stock & Sales Analysis Query**: Joins product and order metrics to identify high-demand products falling below a defined inventory threshold[cite: 6].
- **Database Views**:
  - `V_ORDERS_DETAILS`: Denormalized view combining order details with customer and product metadata[cite: 3, 6].
  - `V_ORDERS_SUMMARY`: Aggregated view displaying total order count and revenue grouped by product category[cite: 3, 6].

### 🛡️ Automated Auditing Trigger
- **`TRG_ORDERS_AUDIT`**: An `AFTER INSERT OR UPDATE FOR EACH ROW` trigger on `ORDERS` that automatically logs every creation and modification event into `ORDERS_LOG` using definer's rights[cite: 3, 6].

---

## ⚡ Concurrency Control Demonstrations

The project includes multi-session scripts simulating real-world concurrency scenarios[cite: 4, 6]:
1. **Row-Level Blocking (`enq: TX - row lock contention`)**:
   - **Session A (`USER1`)** updates a row in `ORDERS` without committing[cite: 4, 6].
   - **Session B (`USER2`)** attempts to update the same row and enters a wait state[cite: 4, 6].
   - **Session C (`MANAGER_USER`)** queries `V$SESSION` to identify the blocker and waiting sessions (`SID`, `SERIAL#`, `EVENT`, `BLOCKING_SESSION`) before releasing the lock via `COMMIT`/`ROLLBACK`[cite: 4, 6].
2. **Deadlock Detection (`ORA-00060`)**:
   - Demonstrates a circular lock dependency between `ORDERS` and `PRODUCTS` across two concurrent sessions (`USER1` and `USER2`), triggering Oracle's automatic deadlock detection (`ORA-00060: deadlock detected while waiting for resource`) followed by clean session recovery[cite: 4, 6].

---

## 🚀 Execution Flow

To reproduce the environment from scratch, execute the SQL scripts in the following sequence[cite: 1, 2]:

```text
1. 01_dba_setup.sql          ──► Create MANAGER_USER & MANAGER_ROLE (run as SYS/PDB Admin)
2. 02_manager_setup.sql      ──► Create USER1 & USER2, assign quotas & ALTER USER demo (run as MANAGER_USER)
3. 03_schema_and_data.sql    ──► Create tables, sequences, constraints & reference data (run as USER1)
4. 04_grants_and_user2.sql   ──► Grant privileges to USER2 & insert initial orders (USER1 & USER2)
5. 05_plsql_objects.sql      ──► Create functions, PLACE_ORDER procedure, views & trigger (run as USER1)
6. 06_testing_and_reports.sql──► Execute procedure tests, function queries & cursor report
7. 07_concurrency_demos.sql  ──► Run multi-session blocking & deadlock scripts

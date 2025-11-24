CREATE DATABASE BankDB;

USE DATABASE BankDB;
USE SCHEMA PUBLIC;

------------------------------
-- Customers Table
------------------------------
CREATE TABLE Customers (
    customer_id INT IDENTITY(1,1) PRIMARY KEY,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    email VARCHAR(100) UNIQUE,
    phone VARCHAR(15),
    address VARCHAR(255),
    date_of_birth DATE
);

------------------------------
-- Branches Table
------------------------------
CREATE TABLE Branches (
    branch_id INT IDENTITY(1,1) PRIMARY KEY,
    branch_name VARCHAR(50),
    location VARCHAR(100)
);

------------------------------
-- Accounts Table
------------------------------
CREATE TABLE Accounts (
    account_id INT IDENTITY(1,1) PRIMARY KEY,
    customer_id INT,
    branch_id INT,
    account_type VARCHAR(20),   -- No CHECK
    balance DECIMAL(15,2) DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP(),
    FOREIGN KEY (customer_id) REFERENCES Customers(customer_id),
    FOREIGN KEY (branch_id) REFERENCES Branches(branch_id)
);


------------------------------
-- Transactions Table
------------------------------
CREATE TABLE Transactions (
    transaction_id INT IDENTITY(1,1) PRIMARY KEY,
    account_id INT,
    transaction_type VARCHAR(20),  -- No CHECK
    amount DECIMAL(15,2),
    transaction_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP(),
    FOREIGN KEY (account_id) REFERENCES Accounts(account_id)
);


------------------------------
-- Loans Table
------------------------------
CREATE TABLE Loans (
    loan_id INT IDENTITY(1,1) PRIMARY KEY,
    customer_id INT,
    branch_id INT,
    loan_type VARCHAR(50),
    loan_amount DECIMAL(15,2),
    interest_rate DECIMAL(5,2),
    start_date DATE,
    end_date DATE,
    FOREIGN KEY (customer_id) REFERENCES Customers(customer_id),
    FOREIGN KEY (branch_id) REFERENCES Branches(branch_id)
);

------------------------------
-- Employees Table
------------------------------
CREATE TABLE Employees (
    employee_id INT IDENTITY(1,1) PRIMARY KEY,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    branch_id INT,
    position VARCHAR(50),
    FOREIGN KEY (branch_id) REFERENCES Branches(branch_id)
);

------------------------------
-- Insert Rows
------------------------------
INSERT INTO Branches(branch_name, location) VALUES
('Central', 'Mumbai'),
('North', 'Delhi');

INSERT INTO Customers(first_name, last_name, email, phone, address, date_of_birth) VALUES
('Advait','Kulkarni','advait@gmail.com','9876543210','Mumbai, India','2000-05-10'),
('Rohan','Sharma','rohan@gmail.com','9123456780','Delhi, India','1995-08-22');

INSERT INTO Accounts(customer_id, branch_id, account_type, balance) VALUES
(1, 1, 'Savings', 50000),
(2, 2, 'Current', 100000);

INSERT INTO Transactions(account_id, transaction_type, amount) VALUES
(1, 'Deposit', 10000),
(1, 'Withdrawal', 5000),
(2, 'Deposit', 20000);

INSERT INTO Loans(customer_id, branch_id, loan_type, loan_amount, interest_rate, start_date, end_date) VALUES
(1, 1, 'Home', 500000, 6.5, '2025-01-01', '2035-01-01'),
(2, 2, 'Car', 300000, 7.0, '2025-03-01', '2030-03-01');

------------------------------------------------------
-- Stored Procedure: deposit_money (Snowflake Scripting)
------------------------------------------------------
CREATE OR REPLACE PROCEDURE deposit_money(acc_id INT, amt DECIMAL(15,2))
RETURNS STRING
LANGUAGE SQL
AS
BEGIN
    UPDATE Accounts SET balance = balance + amt WHERE account_id = acc_id;

    INSERT INTO Transactions(account_id, transaction_type, amount)
    VALUES (acc_id, 'Deposit', amt);

    RETURN 'Deposit successful';
END;

------------------------------------------------------
-- Stored Procedure: withdraw_money
------------------------------------------------------
CREATE OR REPLACE PROCEDURE withdraw_money(acc_id INT, amt DECIMAL(15,2))
RETURNS STRING
LANGUAGE SQL
AS
DECLARE
    current_balance DECIMAL(15,2);
BEGIN
    SELECT balance
    INTO :current_balance
    FROM Accounts
    WHERE account_id = acc_id;

    IF (current_balance >= amt) THEN
        UPDATE Accounts 
        SET balance = balance - amt 
        WHERE account_id = acc_id;

        INSERT INTO Transactions(account_id, transaction_type, amount)
        VALUES (acc_id, 'Withdrawal', amt);

        RETURN 'Withdrawal successful';
    ELSE
        RETURN 'Insufficient balance';
    END IF;
END;

CREATE OR REPLACE STREAM account_stream
ON TABLE Accounts
SHOW_INITIAL_ROWS = FALSE;

CREATE OR REPLACE TABLE BalanceViolations (
    violation_time TIMESTAMP,
    account_id INT,
    old_balance DECIMAL(15,2),
    new_balance DECIMAL(15,2)
);

CREATE OR REPLACE TASK check_negative_balance
WAREHOUSE = COMPUTE_WH
SCHEDULE = '1 MINUTE'
AS
BEGIN
    -- Log violations
    INSERT INTO BalanceViolations(violation_time, account_id, old_balance, new_balance)
    SELECT CURRENT_TIMESTAMP, account_id, metadata$old:balance::DECIMAL, balance
    FROM account_stream
    WHERE balance < 0;

    -- Fix negative balances
    UPDATE Accounts
    SET balance = 0
    WHERE account_id IN (
        SELECT account_id 
        FROM account_stream 
        WHERE balance < 0
    );
END;


ALTER TASK check_negative_balance RESUME;







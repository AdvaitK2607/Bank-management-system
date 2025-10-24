-- Create database
CREATE DATABASE BankDB;
USE BankDB;

-- Customer Table
CREATE TABLE Customers (
    customer_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    email VARCHAR(100) UNIQUE,
    phone VARCHAR(15),
    address VARCHAR(255),
    date_of_birth DATE
);

-- Branch Table
CREATE TABLE Branches (
    branch_id INT AUTO_INCREMENT PRIMARY KEY,
    branch_name VARCHAR(50),
    location VARCHAR(100)
);

-- Account Table
CREATE TABLE Accounts (
    account_id INT AUTO_INCREMENT PRIMARY KEY,
    customer_id INT,
    branch_id INT,
    account_type ENUM('Savings','Current'),
    balance DECIMAL(15,2) DEFAULT 0,
    created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (customer_id) REFERENCES Customers(customer_id),
    FOREIGN KEY (branch_id) REFERENCES Branches(branch_id)
);

-- Transaction Table
CREATE TABLE Transactions (
    transaction_id INT AUTO_INCREMENT PRIMARY KEY,
    account_id INT,
    transaction_type ENUM('Deposit','Withdrawal','Transfer'),
    amount DECIMAL(15,2),
    transaction_date TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
    FOREIGN KEY (account_id) REFERENCES Accounts(account_id)
);

-- Loan Table
CREATE TABLE Loans (
    loan_id INT AUTO_INCREMENT PRIMARY KEY,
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

-- Employee Table
CREATE TABLE Employees (
    employee_id INT AUTO_INCREMENT PRIMARY KEY,
    first_name VARCHAR(50),
    last_name VARCHAR(50),
    branch_id INT,
    position VARCHAR(50),
    FOREIGN KEY (branch_id) REFERENCES Branches(branch_id)
);

-- Branches
INSERT INTO Branches(branch_name, location) VALUES
('Central', 'Mumbai'), 
('North', 'Delhi');

-- Customers
INSERT INTO Customers(first_name, last_name, email, phone, address, date_of_birth) VALUES
('Advait','Kulkarni','advait@gmail.com','9876543210','Mumbai, India','2000-05-10'),
('Rohan','Sharma','rohan@gmail.com','9123456780','Delhi, India','1995-08-22');

-- Accounts
INSERT INTO Accounts(customer_id, branch_id, account_type, balance) VALUES
(1, 1, 'Savings', 50000),
(2, 2, 'Current', 100000);

-- Transactions
INSERT INTO Transactions(account_id, transaction_type, amount) VALUES
(1, 'Deposit', 10000),
(1, 'Withdrawal', 5000),
(2, 'Deposit', 20000);

-- Loans
INSERT INTO Loans(customer_id, branch_id, loan_type, loan_amount, interest_rate, start_date, end_date) VALUES
(1, 1, 'Home', 500000, 6.5, '2025-01-01', '2035-01-01'),
(2, 2, 'Car', 300000, 7.0, '2025-03-01', '2030-03-01');

-- Procedure to deposit money
DELIMITER //
CREATE PROCEDURE deposit_money(IN acc_id INT, IN amt DECIMAL(15,2))
BEGIN
    UPDATE Accounts SET balance = balance + amt WHERE account_id = acc_id;
    INSERT INTO Transactions(account_id, transaction_type, amount) VALUES (acc_id, 'Deposit', amt);
END //
DELIMITER ;

-- Procedure to withdraw money
DELIMITER //
CREATE PROCEDURE withdraw_money(IN acc_id INT, IN amt DECIMAL(15,2))
BEGIN
    DECLARE current_balance DECIMAL(15,2);
    SELECT balance INTO current_balance FROM Accounts WHERE account_id = acc_id;
    IF current_balance >= amt THEN
        UPDATE Accounts SET balance = balance - amt WHERE account_id = acc_id;
        INSERT INTO Transactions(account_id, transaction_type, amount) VALUES (acc_id, 'Withdrawal', amt);
    ELSE
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Insufficient balance';
    END IF;
END //
DELIMITER ;

-- Trigger to prevent negative balance
DELIMITER //
CREATE TRIGGER prevent_negative_balance
BEFORE UPDATE ON Accounts
FOR EACH ROW
BEGIN
    IF NEW.balance < 0 THEN
        SIGNAL SQLSTATE '45000' SET MESSAGE_TEXT = 'Balance cannot be negative';
    END IF;
END //
DELIMITER ;

-- View all accounts of a customer
SELECT * FROM Accounts WHERE customer_id = 1;

-- View transaction history
SELECT * FROM Transactions WHERE account_id = 1 ORDER BY transaction_date DESC;

-- View active loans for a customer
SELECT * FROM Loans WHERE customer_id = 1;

-- Calculate total deposits in a branch
SELECT SUM(amount) AS total_deposits
FROM Transactions t
JOIN Accounts a ON t.account_id = a.account_id
WHERE a.branch_id = 1 AND t.transaction_type='Deposit';




/*
COMPLETE DBMS PROJECT SQL FILE
Project: Event Ticket Booking and Management System
Database: EventTicketBooking

This single file contains:
1. Phase 3: Database creation, 13 tables, constraints, sample data and verification queries.
2. Phase 4: 2 cursor programs, 2 stored procedures, 2 functions and 2 triggers.
*/


-- ==================== PHASE 3: DATABASE AND TABLE SETUP ====================

-- Phase 3 SQL implementation
-- Event Ticket Booking and Management System
-- Source: Appendix B of the user's Phase 3 normalization report.
-- Run once in MySQL Workbench from top to bottom.
-- This script creates EventTicketBooking, 13 tables, sample rows, and verification queries.

CREATE DATABASE IF NOT EXISTS EventTicketBooking;
USE EventTicketBooking;

-- 1. Parent/master tables
CREATE TABLE Customer (
    CustomerID BIGINT PRIMARY KEY,
    GivenName VARCHAR(60) NOT NULL,
    FamilyName VARCHAR(60) NOT NULL,
    Email VARCHAR(254) NOT NULL UNIQUE,
    Phone VARCHAR(25),
    AddressLine VARCHAR(200),
    City VARCHAR(80),
    State VARCHAR(80),
    PostalCode VARCHAR(15),
    AccountStatus VARCHAR(12) NOT NULL DEFAULT 'Active',
    RegistrationDate DATETIME NOT NULL,
    CONSTRAINT chk_customer_status CHECK (AccountStatus IN ('Active','Suspended'))
);

CREATE TABLE Organizer (
    OrganizerID BIGINT PRIMARY KEY,
    OrganizerName VARCHAR(150) NOT NULL,
    ContactEmail VARCHAR(254) NOT NULL UNIQUE,
    ContactPhone VARCHAR(25),
    OrganisationType VARCHAR(40),
    Status VARCHAR(10) NOT NULL DEFAULT 'Active',
    CONSTRAINT chk_organizer_status CHECK (Status IN ('Active','Inactive'))
);

CREATE TABLE EventCategory (
    CategoryID BIGINT PRIMARY KEY,
    CategoryName VARCHAR(80) NOT NULL UNIQUE,
    Description VARCHAR(500),
    Status VARCHAR(10) NOT NULL DEFAULT 'Active',
    CONSTRAINT chk_category_status CHECK (Status IN ('Active','Inactive'))
);

CREATE TABLE Venue (
    VenueID BIGINT PRIMARY KEY,
    VenueName VARCHAR(150) NOT NULL,
    Street VARCHAR(200) NOT NULL,
    City VARCHAR(80) NOT NULL,
    State VARCHAR(80),
    PostalCode VARCHAR(15),
    Capacity INT NOT NULL,
    VenueStatus VARCHAR(10) NOT NULL DEFAULT 'Active',
    CONSTRAINT chk_venue_capacity CHECK (Capacity > 0),
    CONSTRAINT chk_venue_status CHECK (VenueStatus IN ('Active','Inactive'))
);

-- 2. Event and venue structure
CREATE TABLE Event (
    EventID BIGINT PRIMARY KEY,
    EventTitle VARCHAR(200) NOT NULL,
    Description TEXT,
    StartDateTime DATETIME NOT NULL,
    EndDateTime DATETIME NOT NULL,
    EventStatus VARCHAR(12) NOT NULL DEFAULT 'Draft',
    OrganizerID BIGINT NOT NULL,
    CategoryID BIGINT NOT NULL,
    VenueID BIGINT NOT NULL,
    CONSTRAINT fk_event_organizer FOREIGN KEY (OrganizerID) REFERENCES Organizer(OrganizerID),
    CONSTRAINT fk_event_category FOREIGN KEY (CategoryID) REFERENCES EventCategory(CategoryID),
    CONSTRAINT fk_event_venue FOREIGN KEY (VenueID) REFERENCES Venue(VenueID),
    CONSTRAINT chk_event_dates CHECK (EndDateTime > StartDateTime),
    CONSTRAINT chk_event_status CHECK (EventStatus IN ('Draft','Published','Cancelled','Completed'))
);

CREATE TABLE VenueSection (
    SectionID BIGINT PRIMARY KEY,
    SectionName VARCHAR(100) NOT NULL,
    SectionType VARCHAR(20) NOT NULL,
    Capacity INT NOT NULL,
    VenueID BIGINT NOT NULL,
    CONSTRAINT fk_section_venue FOREIGN KEY (VenueID) REFERENCES Venue(VenueID),

     CONSTRAINT uq_section_name UNIQUE (VenueID, SectionName),
     CONSTRAINT chk_section_type CHECK (SectionType IN ('Reserved','GeneralAdmission')),
     CONSTRAINT chk_section_capacity CHECK (Capacity > 0)
);

CREATE TABLE Seat (
    SeatID BIGINT PRIMARY KEY,
    RowLabel VARCHAR(20),
    SeatNumber VARCHAR(20) NOT NULL,
    SeatStatus VARCHAR(12) NOT NULL DEFAULT 'Available',
    SectionID BIGINT NOT NULL,
    CONSTRAINT fk_seat_section FOREIGN KEY (SectionID) REFERENCES VenueSection(SectionID),
    CONSTRAINT uq_seat_in_section UNIQUE (SectionID, SeatNumber),
    CONSTRAINT chk_seat_status CHECK (SeatStatus IN ('Available','Blocked'))
);

CREATE TABLE TicketType (
    TicketTypeID BIGINT PRIMARY KEY,
    TicketTypeName VARCHAR(100) NOT NULL,
    BasePrice DECIMAL(10,2) NOT NULL,
    QuantityLimit INT NOT NULL,
    SalesStart DATETIME NOT NULL,
     SalesEnd DATETIME NOT NULL,
     TicketTypeStatus VARCHAR(12) NOT NULL DEFAULT 'OnSale',
     EventID BIGINT NOT NULL,
     SectionID BIGINT NULL,
     CONSTRAINT fk_tickettype_event FOREIGN KEY (EventID) REFERENCES Event(EventID),
     CONSTRAINT fk_tickettype_section FOREIGN KEY (SectionID) REFERENCES VenueSection(SectionID),
     CONSTRAINT chk_tickettype_price CHECK (BasePrice >= 0),
     CONSTRAINT chk_tickettype_limit CHECK (QuantityLimit > 0),
     CONSTRAINT chk_tickettype_sales_dates CHECK (SalesEnd >= SalesStart),
     CONSTRAINT chk_tickettype_status CHECK (TicketTypeStatus IN ('OnSale','Paused','SoldOut','Closed'))
);

-- 3. Booking and transaction tables
CREATE TABLE Booking (
    BookingID BIGINT PRIMARY KEY,
    BookingDateTime DATETIME NOT NULL,
    BookingStatus VARCHAR(12) NOT NULL DEFAULT 'Pending',
    TotalAmount DECIMAL(12,2) NOT NULL DEFAULT 0,
    CustomerID BIGINT NOT NULL,
    CONSTRAINT fk_booking_customer FOREIGN KEY (CustomerID) REFERENCES Customer(CustomerID),
    CONSTRAINT chk_booking_amount CHECK (TotalAmount >= 0),
    CONSTRAINT chk_booking_status CHECK (BookingStatus IN ('Pending','Confirmed','Cancelled','Expired'))
);

CREATE TABLE BookingLine (
    BookingID BIGINT NOT NULL,
    TicketTypeID BIGINT NOT NULL,
    Quantity INT NOT NULL,
    UnitPriceAtBooking DECIMAL(10,2) NOT NULL,
    DiscountAmount DECIMAL(10,2) NOT NULL DEFAULT 0,
    LineAmount DECIMAL(12,2)
      GENERATED ALWAYS AS (Quantity * UnitPriceAtBooking - DiscountAmount) STORED,
    PRIMARY KEY (BookingID, TicketTypeID),
    CONSTRAINT fk_bookingline_booking FOREIGN KEY (BookingID) REFERENCES Booking(BookingID),
    CONSTRAINT fk_bookingline_tickettype FOREIGN KEY (TicketTypeID) REFERENCES TicketType(TicketTypeID),
    CONSTRAINT chk_bookingline_quantity CHECK (Quantity > 0),
    CONSTRAINT chk_bookingline_price CHECK (UnitPriceAtBooking >= 0),
    CONSTRAINT chk_bookingline_discount CHECK (DiscountAmount >= 0),
    CONSTRAINT chk_bookingline_discount_limit CHECK (DiscountAmount <= Quantity * UnitPriceAtBooking)
);

CREATE TABLE Payment (
    PaymentID BIGINT PRIMARY KEY,
    PaymentReference VARCHAR(120) NOT NULL UNIQUE,
    Amount DECIMAL(12,2) NOT NULL,
    PaymentMethod VARCHAR(30) NOT NULL,
    PaymentDateTime DATETIME,
    PaymentStatus VARCHAR(12) NOT NULL DEFAULT 'Initiated',
    BookingID BIGINT NOT NULL UNIQUE,
    CONSTRAINT fk_payment_booking FOREIGN KEY (BookingID) REFERENCES Booking(BookingID),
    CONSTRAINT chk_payment_amount CHECK (Amount > 0),
    CONSTRAINT chk_payment_status CHECK (PaymentStatus IN ('Initiated','Successful','Failed','Refunded'))
);

CREATE TABLE Ticket (
    TicketID BIGINT PRIMARY KEY,
    TicketCode VARCHAR(120) NOT NULL UNIQUE,
    TicketStatus VARCHAR(12) NOT NULL DEFAULT 'Issued',
    IssueDateTime DATETIME NOT NULL,
    BookingID BIGINT NOT NULL,
    TicketTypeID BIGINT NOT NULL,
    SeatID BIGINT NULL,
    CONSTRAINT fk_ticket_booking FOREIGN KEY (BookingID) REFERENCES Booking(BookingID),
    CONSTRAINT fk_ticket_tickettype FOREIGN KEY (TicketTypeID) REFERENCES TicketType(TicketTypeID),
    CONSTRAINT fk_ticket_seat FOREIGN KEY (SeatID) REFERENCES Seat(SeatID),
    CONSTRAINT chk_ticket_status CHECK (TicketStatus IN ('Issued','Used','Cancelled'))
);

CREATE TABLE CheckIn (
    CheckInID BIGINT PRIMARY KEY,
    CheckInDateTime DATETIME NOT NULL,
    CheckInStatus VARCHAR(10) NOT NULL,
    Gate VARCHAR(40),
    StaffIdentifier VARCHAR(100) NOT NULL,
    TicketID BIGINT NOT NULL UNIQUE,
    CONSTRAINT fk_checkin_ticket FOREIGN KEY (TicketID) REFERENCES Ticket(TicketID),
    CONSTRAINT chk_checkin_status CHECK (CheckInStatus IN ('Accepted','Rejected'))
);

-- 4. Sample data (IDs are explicit for easy classroom verification)
INSERT INTO Customer VALUES
(1,'Aarav','Sharma','aarav@example.com','9876500001','12 Model Town','Rajpura','Punjab','140401','Active','2026-11-01 10:00:00'),
(2,'Meera','Kaur','meera@example.com','9876500002','8 Green Avenue','Patiala','Punjab','147001','Active','2026-11-02 11:00:00');

INSERT INTO Organizer VALUES
(10,'North Star Events','contact@northstar.example','9876500010','Private Company','Active'),
(11,'Campus Activities','events@campus.example','9876500011','Educational','Active');

INSERT INTO EventCategory VALUES
(20,'Music','Live music performances','Active'),
(21,'Technology','Technology conferences and workshops','Active');

INSERT INTO Venue VALUES
(30,'City Auditorium','Main Road','Rajpura','Punjab','140401',1200,'Active'),
(31,'Innovation Hall','University Road','Patiala','Punjab','147001',500,'Active');

INSERT INTO Event VALUES
(40,'Winter Music Night','An evening music event','2026-12-10 18:00:00','2026-12-10 21:00:00','Published',10,20,30),
(41,'AI Student Summit','Student technology summit','2026-12-15 09:00:00','2026-12-15 16:00:00','Published',11,21,31);

INSERT INTO VenueSection VALUES
(50,'Stalls','GeneralAdmission',700,30),
(51,'Balcony','Reserved',300,30),
(52,'Main Hall','GeneralAdmission',450,31);

INSERT INTO Seat VALUES
(60,'A','A-01','Available',51),
(61,'A','A-02','Blocked',51);

INSERT INTO TicketType VALUES
(70,'General Entry',500.00,700,'2026-11-01 00:00:00','2026-12-10 17:00:00','OnSale',40,50),
(71,'Balcony Seat',900.00,300,'2026-11-01 00:00:00','2026-12-10 17:00:00','OnSale',40,51),
(72,'Student Pass',250.00,450,'2026-11-01 00:00:00','2026-12-15 08:00:00','OnSale',41,52);

INSERT INTO Booking VALUES
(80,'2026-11-10 12:00:00','Confirmed',950.00,1),
(81,'2026-11-11 13:30:00','Pending',250.00,2);

INSERT INTO BookingLine (BookingID,TicketTypeID,Quantity,UnitPriceAtBooking,DiscountAmount) VALUES
(80,70,2,500.00,50.00),
(81,72,1,250.00,0.00);

INSERT INTO Payment VALUES
(90,'PAY-2026-0001',950.00,'UPI','2026-11-10 12:05:00','Successful',80);

INSERT INTO Ticket VALUES
(100,'TKT-2026-0001','Issued','2026-11-10 12:06:00',80,70,NULL),
(101,'TKT-2026-0002','Issued','2026-11-10 12:06:00',80,70,NULL);

INSERT INTO CheckIn VALUES
(110,'2026-12-10 18:10:00','Accepted','Gate A','STAFF-01',100);

-- 5. Verification queries
SHOW TABLES;
DESCRIBE BookingLine;
SELECT * FROM Customer;
SELECT * FROM BookingLine;

-- Multi-table JOIN: booking, customer, booking lines, ticket types and event
SELECT b.BookingID, CONCAT(c.GivenName,' ',c.FamilyName) AS CustomerName,
       e.EventTitle, tt.TicketTypeName, bl.Quantity, bl.UnitPriceAtBooking,
       bl.DiscountAmount, bl.LineAmount
FROM Booking b
JOIN Customer c ON c.CustomerID = b.CustomerID
JOIN BookingLine bl ON bl.BookingID = b.BookingID
JOIN TicketType tt ON tt.TicketTypeID = bl.TicketTypeID
JOIN Event e ON e.EventID = tt.EventID
ORDER BY b.BookingID;

-- Ticket and optional check-in
SELECT t.TicketCode, t.TicketStatus, ci.CheckInDateTime, ci.CheckInStatus
FROM Ticket t
LEFT JOIN CheckIn ci ON ci.TicketID = t.TicketID
ORDER BY t.TicketID;

-- Verify generated line amount
SELECT BookingID, TicketTypeID, Quantity, UnitPriceAtBooking,
       DiscountAmount, LineAmount
FROM BookingLine;

-- Verify uniqueness and FK constraints: run separately; each is expected to fail.
-- Duplicate email:
-- INSERT INTO Customer VALUES (3,'Test','User','aarav@example.com',NULL,NULL,NULL,NULL,NULL,'Active',NOW());
-- Invalid customer FK:
-- INSERT INTO Booking VALUES (99,NOW(),'Pending',100,9999);
-- Duplicate payment for the same booking:
-- INSERT INTO Payment VALUES (91,'PAY-2026-0002',100,'Card',NOW(),'Successful',80);

-- Dependency preservation / lossless join validation:
-- The following reconstructs ticket + booking + customer + ticket type + event details.
SELECT t.TicketID, t.TicketCode, b.BookingID, c.CustomerID, c.Email,
       tt.TicketTypeID, tt.TicketTypeName, e.EventID, e.EventTitle
FROM Ticket t
JOIN Booking b ON b.BookingID = t.BookingID
JOIN Customer c ON c.CustomerID = b.CustomerID
JOIN TicketType tt ON tt.TicketTypeID = t.TicketTypeID
JOIN Event e ON e.EventID = tt.EventID;


-- ==================== PHASE 4: APPLIED STORED PROGRAMS ====================

-- PHASE 4: APPLIED STORED PROGRAMS
-- Event Ticket Booking and Management System
-- Database: EventTicketBooking
-- Run the Phase 3 SQL script first. Then run this file.
-- MySQL 8.0+ recommended.

USE EventTicketBooking;

-- Remove previous Phase 4 objects so this script can be rerun.
DROP TRIGGER IF EXISTS trg_validate_payment_before_insert;
DROP TRIGGER IF EXISTS trg_validate_booking_status_before_update;
DROP PROCEDURE IF EXISTS cursor_event_booking_report;
DROP PROCEDURE IF EXISTS cursor_pending_payment_report;
DROP PROCEDURE IF EXISTS confirm_booking;
DROP PROCEDURE IF EXISTS recalculate_booking_total;
DROP FUNCTION IF EXISTS fn_booking_total;
DROP FUNCTION IF EXISTS fn_available_tickets;

DELIMITER $$

/* ============================================================
   A. CURSOR PROGRAM 1
   Title: cursor_event_booking_report
   Aim: Process every event individually and report booking count,
        tickets booked and booking revenue.
   ============================================================ */
CREATE PROCEDURE cursor_event_booking_report()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_event_id BIGINT;
    DECLARE v_event_title VARCHAR(200);
    DECLARE v_booking_count INT DEFAULT 0;
    DECLARE v_ticket_quantity BIGINT DEFAULT 0;
    DECLARE v_revenue DECIMAL(14,2) DEFAULT 0.00;

    DECLARE cur_events CURSOR FOR
        SELECT EventID, EventTitle
        FROM Event
        ORDER BY EventID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS tmp_event_booking_report;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_event_booking_report;
    CREATE TEMPORARY TABLE tmp_event_booking_report (
        EventID BIGINT,
        EventTitle VARCHAR(200),
        BookingCount INT,
        TicketsBooked BIGINT,
        BookingRevenue DECIMAL(14,2)
    );

    OPEN cur_events;

    event_loop: LOOP
        FETCH cur_events INTO v_event_id, v_event_title;

        IF v_done = 1 THEN
            LEAVE event_loop;
        END IF;

        SELECT COUNT(DISTINCT b.BookingID),
               COALESCE(SUM(bl.Quantity), 0),
               COALESCE(SUM(bl.LineAmount), 0)
        INTO v_booking_count, v_ticket_quantity, v_revenue
        FROM Booking b
        JOIN BookingLine bl ON bl.BookingID = b.BookingID
        JOIN TicketType tt ON tt.TicketTypeID = bl.TicketTypeID
        WHERE tt.EventID = v_event_id
          AND b.BookingStatus IN ('Pending', 'Confirmed');

        INSERT INTO tmp_event_booking_report
        VALUES (v_event_id, v_event_title, v_booking_count,
                v_ticket_quantity, v_revenue);
    END LOOP;

    CLOSE cur_events;

    SELECT * FROM tmp_event_booking_report ORDER BY EventID;
    DROP TEMPORARY TABLE IF EXISTS tmp_event_booking_report;
END$$

/* ============================================================
   A. CURSOR PROGRAM 2
   Title: cursor_pending_payment_report
   Aim: Fetch pending bookings one by one and show their payment
        status and amount awaiting payment.
   ============================================================ */
CREATE PROCEDURE cursor_pending_payment_report()
BEGIN
    DECLARE v_done INT DEFAULT 0;
    DECLARE v_booking_id BIGINT;
    DECLARE v_customer_id BIGINT;
    DECLARE v_total DECIMAL(12,2);
    DECLARE v_payment_status VARCHAR(12);
    DECLARE v_payment_amount DECIMAL(12,2);

    DECLARE cur_pending CURSOR FOR
        SELECT b.BookingID, b.CustomerID, b.TotalAmount,
               COALESCE(p.PaymentStatus, 'Not Created'),
               COALESCE(p.Amount, 0)
        FROM Booking b
        LEFT JOIN Payment p ON p.BookingID = b.BookingID
        WHERE b.BookingStatus = 'Pending'
        ORDER BY b.BookingID;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_done = 1;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        DROP TEMPORARY TABLE IF EXISTS tmp_pending_payment_report;
        RESIGNAL;
    END;

    DROP TEMPORARY TABLE IF EXISTS tmp_pending_payment_report;
    CREATE TEMPORARY TABLE tmp_pending_payment_report (
        BookingID BIGINT,
        CustomerID BIGINT,
        BookingTotal DECIMAL(12,2),
        PaymentStatus VARCHAR(12),
        PaymentAmount DECIMAL(12,2)
    );

    OPEN cur_pending;

    pending_loop: LOOP
        FETCH cur_pending
        INTO v_booking_id, v_customer_id, v_total,
             v_payment_status, v_payment_amount;

        IF v_done = 1 THEN
            LEAVE pending_loop;
        END IF;

        INSERT INTO tmp_pending_payment_report
        VALUES (v_booking_id, v_customer_id, v_total,
                v_payment_status, v_payment_amount);
    END LOOP;

    CLOSE cur_pending;

    SELECT * FROM tmp_pending_payment_report ORDER BY BookingID;
    DROP TEMPORARY TABLE IF EXISTS tmp_pending_payment_report;
END$$

/* ============================================================
   B. STORED PROCEDURE 1
   Title: confirm_booking
   Aim: Confirm a booking only when a successful payment exists
        and the payment amount matches the booking total.
   ============================================================ */
CREATE PROCEDURE confirm_booking(
    IN p_booking_id BIGINT,
    OUT p_message VARCHAR(255)
)
BEGIN
    DECLARE v_booking_total DECIMAL(12,2);
    DECLARE v_booking_status VARCHAR(12);
    DECLARE v_payment_status VARCHAR(12);
    DECLARE v_payment_amount DECIMAL(12,2);
    DECLARE v_found INT DEFAULT 1;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_message = 'Booking confirmation failed due to a database error.';
    END;

    START TRANSACTION;

    SELECT TotalAmount, BookingStatus
    INTO v_booking_total, v_booking_status
    FROM Booking
    WHERE BookingID = p_booking_id
    FOR UPDATE;

    IF v_found = 0 THEN
        ROLLBACK;
        SET p_message = 'Error: booking does not exist.';
    ELSEIF v_booking_status = 'Cancelled' OR v_booking_status = 'Expired' THEN
        ROLLBACK;
        SET p_message = 'Error: cancelled or expired booking cannot be confirmed.';
    ELSE
        SET v_found = 1;

        SELECT PaymentStatus, Amount
        INTO v_payment_status, v_payment_amount
        FROM Payment
        WHERE BookingID = p_booking_id;

        IF v_found = 0 THEN
            ROLLBACK;
            SET p_message = 'Error: payment record not found.';
        ELSEIF v_payment_status <> 'Successful' THEN
            ROLLBACK;
            SET p_message = 'Error: payment is not successful.';
        ELSEIF v_payment_amount <> v_booking_total THEN
            ROLLBACK;
            SET p_message = 'Error: payment amount does not match booking total.';
        ELSE
            UPDATE Booking
            SET BookingStatus = 'Confirmed'
            WHERE BookingID = p_booking_id;

            COMMIT;
            SET p_message = 'Booking confirmed successfully.';
        END IF;
    END IF;
END$$

/* ============================================================
   B. STORED PROCEDURE 2
   Title: recalculate_booking_total
   Aim: Recalculate and update a booking total from its booking
        lines, then return the updated total through an OUT value.
   ============================================================ */
CREATE PROCEDURE recalculate_booking_total(
    IN p_booking_id BIGINT,
    OUT p_new_total DECIMAL(12,2)
)
BEGIN
    DECLARE v_found INT DEFAULT 1;
    DECLARE v_existing_booking_id BIGINT;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;
    DECLARE EXIT HANDLER FOR SQLEXCEPTION
    BEGIN
        ROLLBACK;
        SET p_new_total = NULL;
    END;

    START TRANSACTION;

    SET v_found = 1;
    SELECT BookingID INTO v_existing_booking_id
    FROM Booking
    WHERE BookingID = p_booking_id
    FOR UPDATE;

    IF v_found = 0 THEN
        ROLLBACK;
        SET p_new_total = NULL;
    ELSE
        SELECT COALESCE(SUM(LineAmount), 0)
        INTO p_new_total
        FROM BookingLine
        WHERE BookingID = p_booking_id;

        UPDATE Booking
        SET TotalAmount = p_new_total
        WHERE BookingID = p_booking_id;

        COMMIT;
    END IF;
END$$

/* ============================================================
   C. FUNCTION 1
   Title: fn_booking_total
   Aim: Return the calculated total of a booking.
   ============================================================ */
CREATE FUNCTION fn_booking_total(p_booking_id BIGINT)
RETURNS DECIMAL(12,2)
READS SQL DATA
BEGIN
    DECLARE v_total DECIMAL(12,2) DEFAULT 0.00;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_total = 0.00;

    SELECT COALESCE(SUM(LineAmount), 0.00)
    INTO v_total
    FROM BookingLine
    WHERE BookingID = p_booking_id;

    RETURN COALESCE(v_total, 0.00);
END$$

/* ============================================================
   C. FUNCTION 2
   Title: fn_available_tickets
   Aim: Return remaining inventory for a ticket type after
        subtracting quantities in pending and confirmed bookings.
   ============================================================ */
CREATE FUNCTION fn_available_tickets(p_ticket_type_id BIGINT)
RETURNS BIGINT
READS SQL DATA
BEGIN
    DECLARE v_limit BIGINT DEFAULT NULL;
    DECLARE v_booked BIGINT DEFAULT 0;
    DECLARE v_found INT DEFAULT 1;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;

    SELECT QuantityLimit
    INTO v_limit
    FROM TicketType
    WHERE TicketTypeID = p_ticket_type_id;

    IF v_found = 0 THEN
        RETURN 0;
    END IF;

    SELECT COALESCE(SUM(bl.Quantity), 0)
    INTO v_booked
    FROM BookingLine bl
    JOIN Booking b ON b.BookingID = bl.BookingID
    WHERE bl.TicketTypeID = p_ticket_type_id
      AND b.BookingStatus IN ('Pending', 'Confirmed');

    RETURN GREATEST(v_limit - v_booked, 0);
END$$

/* ============================================================
   D. TRIGGER 1
   Title: trg_validate_payment_before_insert
   Aim: Reject a payment if its booking does not exist, is not
        payable, or the amount differs from the booking total.
   ============================================================ */
CREATE TRIGGER trg_validate_payment_before_insert
BEFORE INSERT ON Payment
FOR EACH ROW
BEGIN
    DECLARE v_total DECIMAL(12,2);
    DECLARE v_status VARCHAR(12);
    DECLARE v_found INT DEFAULT 1;

    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;

    SELECT TotalAmount, BookingStatus
    INTO v_total, v_status
    FROM Booking
    WHERE BookingID = NEW.BookingID;

    IF v_found = 0 THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment rejected: booking does not exist.';
    ELSEIF v_status IN ('Cancelled', 'Expired') THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment rejected: booking is cancelled or expired.';
    ELSEIF NEW.Amount <= 0 OR NEW.Amount <> v_total THEN
        SIGNAL SQLSTATE '45000'
            SET MESSAGE_TEXT = 'Payment rejected: amount must equal the booking total.';
    END IF;
END$$

/* ============================================================
   D. TRIGGER 2
   Title: trg_validate_booking_status_before_update
   Aim: Prevent a booking from being changed to Confirmed unless
        a successful payment matching the total exists.
   ============================================================ */
CREATE TRIGGER trg_validate_booking_status_before_update
BEFORE UPDATE ON Booking
FOR EACH ROW
BEGIN
    DECLARE v_payment_status VARCHAR(12);
    DECLARE v_payment_amount DECIMAL(12,2);
    DECLARE v_found INT DEFAULT 1;
    DECLARE CONTINUE HANDLER FOR NOT FOUND SET v_found = 0;

    IF NEW.BookingStatus = 'Confirmed'
       AND OLD.BookingStatus <> 'Confirmed' THEN

        SELECT PaymentStatus, Amount
        INTO v_payment_status, v_payment_amount
        FROM Payment
        WHERE BookingID = NEW.BookingID;

        IF v_found = 0 THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Confirmation rejected: payment record not found.';
        ELSEIF v_payment_status <> 'Successful' THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Confirmation rejected: payment is not successful.';
        ELSEIF v_payment_amount <> NEW.TotalAmount THEN
            SIGNAL SQLSTATE '45000'
                SET MESSAGE_TEXT = 'Confirmation rejected: payment does not match booking total.';
        END IF;
    END IF;
END$$

DELIMITER ;

-- ============================================================
-- EXECUTION / DEMONSTRATION COMMANDS
-- Run each section separately when capturing screenshots.
-- ============================================================

-- Cursor Program 1:
CALL cursor_event_booking_report();

-- Cursor Program 2:
CALL cursor_pending_payment_report();

-- Stored Procedure 1:
SET @confirmation_message = '';
CALL confirm_booking(80, @confirmation_message);
SELECT @confirmation_message AS Result;

-- Stored Procedure 2:
SET @updated_total = 0;
CALL recalculate_booking_total(80, @updated_total);
SELECT @updated_total AS RecalculatedTotal;

-- Function 1:
SELECT fn_booking_total(80) AS BookingTotal;

-- Function 2:
SELECT fn_available_tickets(70) AS AvailableTickets;

-- Trigger 1 successful demonstration:
-- This is an example for a new pending booking with a matching total.
-- Create the booking and booking line first, then insert a payment.
-- Example:
-- INSERT INTO Booking (BookingID, BookingDateTime, BookingStatus, TotalAmount, CustomerID)
-- VALUES (900, NOW(), 'Pending', 250.00, 1);
-- INSERT INTO Payment
-- (PaymentID, PaymentReference, Amount, PaymentMethod, PaymentDateTime, PaymentStatus, BookingID)
-- VALUES (901, 'PAY-PHASE4-900', 250.00, 'UPI', NOW(), 'Successful', 900);
-- A wrong amount should raise SQLSTATE 45000:
-- INSERT INTO Payment
-- (PaymentID, PaymentReference, Amount, PaymentMethod, PaymentDateTime, PaymentStatus, BookingID)
-- VALUES (902, 'PAY-PHASE4-901', 100.00, 'UPI', NOW(), 'Successful', 900);

-- Trigger 2 successful demonstration:
-- On an unpaid pending booking, this should be rejected:
-- UPDATE Booking SET BookingStatus = 'Confirmed' WHERE BookingID = 81;
-- On a booking with a successful matching payment, this is allowed:
-- UPDATE Booking SET BookingStatus = 'Confirmed' WHERE BookingID = 80;

-- Verification:
-- SHOW PROCEDURE STATUS WHERE Db = 'EventTicketBooking';
-- SHOW FUNCTION STATUS WHERE Db = 'EventTicketBooking';
-- SHOW TRIGGERS FROM EventTicketBooking;

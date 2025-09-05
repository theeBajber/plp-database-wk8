-- Creates DB, tables, constraints, and relationships.

DROP DATABASE IF EXISTS library_db;
CREATE DATABASE library_db CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE library_db;

-- Reference tables
CREATE TABLE publishers (
  publisher_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(150) NOT NULL UNIQUE,
  website VARCHAR(255),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP
);

CREATE TABLE categories (
  category_id INT AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE
);

CREATE TABLE authors (
  author_id INT AUTO_INCREMENT PRIMARY KEY,
  first_name VARCHAR(100) NOT NULL,
  last_name  VARCHAR(100) NOT NULL,
  UNIQUE KEY uq_author_name (first_name, last_name)
);

-- Core entities
CREATE TABLE books (
  book_id INT AUTO_INCREMENT PRIMARY KEY,
  isbn13 CHAR(13) NOT NULL UNIQUE,
  title VARCHAR(255) NOT NULL,
  publisher_id INT,
  published_year YEAR,
  pages INT CHECK (pages > 0),
  language_code VARCHAR(10),
  created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_books_publisher
    FOREIGN KEY (publisher_id) REFERENCES publishers(publisher_id)
    ON UPDATE CASCADE ON DELETE SET NULL
);

-- Many-to-many: books ↔ authors
CREATE TABLE book_authors (
  book_id INT NOT NULL,
  author_id INT NOT NULL,
  PRIMARY KEY (book_id, author_id),
  CONSTRAINT fk_ba_book
    FOREIGN KEY (book_id) REFERENCES books(book_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_ba_author
    FOREIGN KEY (author_id) REFERENCES authors(author_id)
    ON UPDATE CASCADE ON DELETE CASCADE
);

-- Many-to-many: books ↔ categories
CREATE TABLE book_categories (
  book_id INT NOT NULL,
  category_id INT NOT NULL,
  PRIMARY KEY (book_id, category_id),
  CONSTRAINT fk_bc_book
    FOREIGN KEY (book_id) REFERENCES books(book_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_bc_category
    FOREIGN KEY (category_id) REFERENCES categories(category_id)
    ON UPDATE CASCADE ON DELETE CASCADE
);

-- Physical copies of a title (barcode-level)
CREATE TABLE copies (
  copy_id INT AUTO_INCREMENT PRIMARY KEY,
  book_id INT NOT NULL,
  barcode VARCHAR(64) NOT NULL UNIQUE,
  status ENUM('available','on_loan','reserved','lost') NOT NULL DEFAULT 'available',
  location VARCHAR(100),
  CONSTRAINT fk_copies_book
    FOREIGN KEY (book_id) REFERENCES books(book_id)
    ON UPDATE CASCADE ON DELETE CASCADE
);

-- People
CREATE TABLE members (
  member_id INT AUTO_INCREMENT PRIMARY KEY,
  full_name VARCHAR(150) NOT NULL,
  email VARCHAR(150) NOT NULL UNIQUE,
  phone VARCHAR(30),
  joined_at DATE NOT NULL DEFAULT (CURRENT_DATE)
);

CREATE TABLE staff (
  staff_id INT AUTO_INCREMENT PRIMARY KEY,
  full_name VARCHAR(150) NOT NULL,
  email VARCHAR(150) NOT NULL UNIQUE,
  role ENUM('librarian','assistant','admin') NOT NULL DEFAULT 'assistant',
  hired_at DATE NOT NULL DEFAULT (CURRENT_DATE)
);

-- Circulation
CREATE TABLE loans (
  loan_id INT AUTO_INCREMENT PRIMARY KEY,
  copy_id INT NOT NULL,
  member_id INT NOT NULL,
  loan_date DATE NOT NULL DEFAULT (CURRENT_DATE),
  due_date  DATE NOT NULL,
  return_date DATE NULL,
  CONSTRAINT fk_loans_copy
    FOREIGN KEY (copy_id) REFERENCES copies(copy_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT fk_loans_member
    FOREIGN KEY (member_id) REFERENCES members(member_id)
    ON UPDATE CASCADE ON DELETE RESTRICT,
  CONSTRAINT ck_due_after_loan CHECK (due_date >= loan_date)
);

CREATE INDEX ix_loans_member ON loans(member_id);
CREATE INDEX ix_loans_copy ON loans(copy_id);
CREATE INDEX ix_books_title ON books(title);

-- Reservations (place in queue for a specific copy)
CREATE TABLE reservations (
  reservation_id INT AUTO_INCREMENT PRIMARY KEY,
  copy_id INT NOT NULL,
  member_id INT NOT NULL,
  reserved_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  status ENUM('active','fulfilled','canceled') NOT NULL DEFAULT 'active',
  CONSTRAINT fk_res_copy
    FOREIGN KEY (copy_id) REFERENCES copies(copy_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  CONSTRAINT fk_res_member
    FOREIGN KEY (member_id) REFERENCES members(member_id)
    ON UPDATE CASCADE ON DELETE CASCADE,
  UNIQUE KEY uq_active_reservation (copy_id, member_id, status)
);

-- Sample seed data (optional for testing)
INSERT INTO publishers(name, website) VALUES
('OpenBooks Press','https://openbooks.example'),
('BrightLeaf','https://brightleaf.example');

INSERT INTO categories(name) VALUES ('Computer Science'),('History'),('Fiction');

INSERT INTO authors(first_name,last_name) VALUES
('Donald','Knuth'),('Ada','Lovelace'),('Tim','Berners-Lee');

INSERT INTO books(isbn13,title,publisher_id,published_year,pages,language_code) VALUES
('9780131103627','The C Programming Language',1,1988,274,'en'),
('9780201558029','Concrete Mathematics',2,1994,672,'en');

INSERT INTO book_authors(book_id,author_id) VALUES (1,1),(2,1);
INSERT INTO book_categories(book_id,category_id) VALUES (1,1),(2,1);

INSERT INTO copies(book_id,barcode,location) VALUES
(1,'BC001','Main-Stack-A1'),
(1,'BC002','Main-Stack-A1'),
(2,'BC003','Main-Stack-A2');

INSERT INTO members(full_name,email,phone) VALUES
('Jane Doe','jane@example.com','+254700000001'),
('Ali Noor','ali@example.com','+254700000002');

INSERT INTO staff(full_name,email,role) VALUES
('Mary Wambui','mary@example.com','librarian');

-- Example: a loan
INSERT INTO loans(copy_id,member_id,loan_date,due_date)
VALUES (1,1,CURRENT_DATE, DATE_ADD(CURRENT_DATE, INTERVAL 14 DAY));


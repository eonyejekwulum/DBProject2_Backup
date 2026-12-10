-- Anna's Flooring: complete MySQL 8+ schema
-- Run this file in MySQL Workbench as a database administrator.
CREATE DATABASE IF NOT EXISTS annas_flooring CHARACTER SET utf8mb4 COLLATE utf8mb4_unicode_ci;
USE annas_flooring;
SET NAMES utf8mb4;

CREATE TABLE IF NOT EXISTS users (
  user_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  email VARCHAR(255) NOT NULL UNIQUE,
  password_hash VARCHAR(255) NOT NULL,
  fname VARCHAR(100) NOT NULL,
  lname VARCHAR(100) NOT NULL,
  role ENUM('client','admin') NOT NULL DEFAULT 'client',
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS clients (
  client_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL UNIQUE,
  address VARCHAR(500) NOT NULL,
  phone VARCHAR(40) NOT NULL,
  registered_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_clients_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS admins (
  admin_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  user_id BIGINT UNSIGNED NOT NULL UNIQUE,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_admins_user FOREIGN KEY (user_id) REFERENCES users(user_id) ON DELETE CASCADE
) ENGINE=InnoDB;

-- DEMO ONLY: this table stores clearly fake card identifiers for classroom/local testing.
-- It deliberately rejects ordinary payment-card numbers and never stores CVV/security codes.
CREATE TABLE IF NOT EXISTS payment_methods (
  payment_method_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  client_id BIGINT UNSIGNED NOT NULL,
  cardholder_name VARCHAR(160) NOT NULL,
  card_brand VARCHAR(40) NOT NULL DEFAULT 'Demo',
  demo_card_number VARCHAR(32) NOT NULL,
  last4 CHAR(4) NOT NULL,
  exp_month TINYINT UNSIGNED NOT NULL,
  exp_year SMALLINT UNSIGNED NOT NULL,
  is_default BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT uq_demo_card_per_client UNIQUE(client_id,demo_card_number),
  CONSTRAINT chk_demo_card_prefix CHECK (demo_card_number LIKE 'DEMO-%'),
  CONSTRAINT chk_demo_exp_month CHECK (exp_month BETWEEN 1 AND 12),
  CONSTRAINT fk_payment_methods_client FOREIGN KEY (client_id) REFERENCES clients(client_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS product_categories (
  category_id INT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  name VARCHAR(100) NOT NULL UNIQUE,
  description VARCHAR(500) NULL
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS product_catalog (
  material_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  category_id INT UNSIGNED NULL,
  name VARCHAR(255) NOT NULL,
  material VARCHAR(255) NULL,
  dimensions VARCHAR(255) NULL,
  color VARCHAR(120) NULL,
  description TEXT NULL,
  type VARCHAR(120) NOT NULL,
  coverage_per_box DECIMAL(10,2) NULL,
  unit_price DECIMAL(12,2) NOT NULL,
  pricing_unit ENUM('sq_ft','box','piece','linear_ft','each') NOT NULL DEFAULT 'sq_ft',
  brand VARCHAR(255) NULL,
  sku VARCHAR(80) NULL UNIQUE,
  is_active BOOLEAN NOT NULL DEFAULT TRUE,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_products_category FOREIGN KEY (category_id) REFERENCES product_categories(category_id) ON DELETE SET NULL,
  CONSTRAINT chk_product_price CHECK (unit_price >= 0),
  CONSTRAINT chk_product_coverage CHECK (coverage_per_box IS NULL OR coverage_per_box > 0)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS project_requests (
  project_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  client_id BIGINT UNSIGNED NOT NULL,
  service_address VARCHAR(500) NOT NULL,
  preferred_start_date DATE NULL,
  preferred_end_date DATE NULL,
  proposed_budget DECIMAL(12,2) NULL,
  notes TEXT NULL,
  status ENUM('submitted','under_review','quoted','accepted','rejected','canceled','converted') NOT NULL DEFAULT 'submitted',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  updated_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP ON UPDATE CURRENT_TIMESTAMP,
  CONSTRAINT fk_projects_client FOREIGN KEY (client_id) REFERENCES clients(client_id),
  CONSTRAINT chk_project_dates CHECK (preferred_end_date IS NULL OR preferred_start_date IS NULL OR preferred_end_date >= preferred_start_date),
  CONSTRAINT chk_project_budget CHECK (proposed_budget IS NULL OR proposed_budget >= 0),
  INDEX idx_project_client_created(client_id, created_at), INDEX idx_project_status(status)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS rooms (
  room_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  project_id BIGINT UNSIGNED NOT NULL,
  name VARCHAR(150) NOT NULL,
  current_floor VARCHAR(255) NULL,
  removal_required BOOLEAN NOT NULL DEFAULT FALSE,
  width_ft DECIMAL(10,2) NULL,
  length_ft DECIMAL(10,2) NULL,
  area_sqft DECIMAL(12,2) NULL,
  installation_preference VARCHAR(120) NULL,
  notes TEXT NULL,
  CONSTRAINT fk_rooms_project FOREIGN KEY (project_id) REFERENCES project_requests(project_id) ON DELETE CASCADE,
  CONSTRAINT chk_room_dimensions CHECK ((width_ft IS NULL OR width_ft > 0) AND (length_ft IS NULL OR length_ft > 0) AND (area_sqft IS NULL OR area_sqft > 0)),
  INDEX idx_rooms_project(project_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS room_products (
  room_product_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  room_id BIGINT UNSIGNED NOT NULL,
  material_id BIGINT UNSIGNED NOT NULL,
  requested_quantity DECIMAL(12,2) NULL,
  quantity_unit VARCHAR(30) NOT NULL DEFAULT 'sq_ft',
  is_primary BOOLEAN NOT NULL DEFAULT TRUE,
  notes VARCHAR(500) NULL,
  CONSTRAINT fk_room_products_room FOREIGN KEY (room_id) REFERENCES rooms(room_id) ON DELETE CASCADE,
  CONSTRAINT fk_room_products_product FOREIGN KEY (material_id) REFERENCES product_catalog(material_id),
  CONSTRAINT chk_requested_quantity CHECK (requested_quantity IS NULL OR requested_quantity > 0),
  INDEX idx_room_products_product(material_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS project_photos (
  photo_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  project_id BIGINT UNSIGNED NOT NULL,
  storage_path VARCHAR(500) NOT NULL,
  original_name VARCHAR(255) NOT NULL,
  mime_type VARCHAR(100) NOT NULL,
  uploaded_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_photos_project FOREIGN KEY (project_id) REFERENCES project_requests(project_id) ON DELETE CASCADE,
  INDEX idx_photos_project(project_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS quotes (
  quote_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  project_id BIGINT UNSIGNED NOT NULL,
  revision_no INT UNSIGNED NOT NULL DEFAULT 1,
  supersedes_quote_id BIGINT UNSIGNED NULL,
  created_by_user_id BIGINT UNSIGNED NOT NULL,
  quote_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  proposed_install_start DATE NULL,
  proposed_install_end DATE NULL,
  estimated_material_cost DECIMAL(12,2) NOT NULL DEFAULT 0,
  estimated_labor_cost DECIMAL(12,2) NOT NULL DEFAULT 0,
  other_charges DECIMAL(12,2) NOT NULL DEFAULT 0,
  discount_amount DECIMAL(12,2) NOT NULL DEFAULT 0,
  total_price DECIMAL(12,2) NOT NULL DEFAULT 0,
  status ENUM('draft','sent','countered','accepted','rejected','canceled','superseded') NOT NULL DEFAULT 'draft',
  note TEXT NULL,
  responded_at TIMESTAMP NULL,
  UNIQUE KEY uq_quote_revision(project_id, revision_no),
  CONSTRAINT fk_quotes_project FOREIGN KEY (project_id) REFERENCES project_requests(project_id),
  CONSTRAINT fk_quotes_previous FOREIGN KEY (supersedes_quote_id) REFERENCES quotes(quote_id) ON DELETE SET NULL,
  CONSTRAINT fk_quotes_creator FOREIGN KEY (created_by_user_id) REFERENCES users(user_id),
  CONSTRAINT chk_quote_amounts CHECK (estimated_material_cost >= 0 AND estimated_labor_cost >= 0 AND other_charges >= 0 AND discount_amount >= 0 AND total_price >= 0),
  INDEX idx_quotes_project_status(project_id,status), INDEX idx_quotes_date_status(quote_date,status)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS quote_line_items (
  quote_line_item_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  quote_id BIGINT UNSIGNED NOT NULL,
  material_id BIGINT UNSIGNED NULL,
  item_type ENUM('material','removal','labor','underlayment','trim','stairs','delivery','discount','other') NOT NULL,
  description VARCHAR(500) NOT NULL,
  quantity DECIMAL(12,2) NOT NULL DEFAULT 1,
  unit VARCHAR(30) NOT NULL DEFAULT 'each',
  waste_percentage DECIMAL(5,2) NOT NULL DEFAULT 0,
  unit_price DECIMAL(12,2) NOT NULL DEFAULT 0,
  line_total DECIMAL(12,2) NOT NULL DEFAULT 0,
  estimated_quantity DECIMAL(12,2) NULL,
  CONSTRAINT fk_quote_items_quote FOREIGN KEY (quote_id) REFERENCES quotes(quote_id) ON DELETE CASCADE,
  CONSTRAINT fk_quote_items_product FOREIGN KEY (material_id) REFERENCES product_catalog(material_id) ON DELETE SET NULL,
  CONSTRAINT chk_quote_item_values CHECK (quantity >= 0 AND waste_percentage >= 0 AND unit_price >= 0 AND ((item_type='discount' AND line_total <= 0) OR (item_type<>'discount' AND line_total >= 0))),
  INDEX idx_quote_items_quote(quote_id), INDEX idx_quote_items_product(material_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS negotiation_messages (
  message_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  quote_id BIGINT UNSIGNED NOT NULL,
  sender_user_id BIGINT UNSIGNED NOT NULL,
  message_type ENUM('message','counterproposal','acceptance','rejection','cancellation') NOT NULL DEFAULT 'message',
  body TEXT NOT NULL,
  requested_budget DECIMAL(12,2) NULL,
  requested_install_date DATE NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_negotiation_quote FOREIGN KEY (quote_id) REFERENCES quotes(quote_id),
  CONSTRAINT fk_negotiation_sender FOREIGN KEY (sender_user_id) REFERENCES users(user_id),
  INDEX idx_negotiation_quote_date(quote_id,created_at)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS installation_orders (
  installation_order_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  quote_id BIGINT UNSIGNED NOT NULL UNIQUE,
  project_id BIGINT UNSIGNED NOT NULL,
  accepted_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  scheduled_start DATE NULL,
  scheduled_end DATE NULL,
  actual_install_date DATE NULL,
  completion_date DATE NULL,
  status ENUM('scheduled','in_progress','completed','canceled') NOT NULL DEFAULT 'scheduled',
  completion_notes TEXT NULL,
  agreed_total DECIMAL(12,2) NOT NULL,
  CONSTRAINT fk_orders_quote FOREIGN KEY (quote_id) REFERENCES quotes(quote_id),
  CONSTRAINT fk_orders_project FOREIGN KEY (project_id) REFERENCES project_requests(project_id),
  CONSTRAINT chk_order_total CHECK (agreed_total >= 0),
  INDEX idx_orders_status_completion(status,completion_date)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS material_usage (
  material_usage_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  installation_order_id BIGINT UNSIGNED NOT NULL,
  material_id BIGINT UNSIGNED NOT NULL,
  quote_line_item_id BIGINT UNSIGNED NULL,
  estimated_quantity DECIMAL(12,2) NOT NULL,
  actual_quantity DECIMAL(12,2) NOT NULL,
  unit VARCHAR(30) NOT NULL DEFAULT 'sq_ft',
  actual_unit_cost DECIMAL(12,2) NOT NULL DEFAULT 0,
  recorded_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_usage_order FOREIGN KEY (installation_order_id) REFERENCES installation_orders(installation_order_id),
  CONSTRAINT fk_usage_product FOREIGN KEY (material_id) REFERENCES product_catalog(material_id),
  CONSTRAINT fk_usage_quote_item FOREIGN KEY (quote_line_item_id) REFERENCES quote_line_items(quote_line_item_id) ON DELETE SET NULL,
  CONSTRAINT chk_usage_qty CHECK (estimated_quantity >= 0 AND actual_quantity >= 0 AND actual_unit_cost >= 0),
  INDEX idx_usage_product(material_id), INDEX idx_usage_order(installation_order_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS bills (
  bill_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  installation_order_id BIGINT UNSIGNED NOT NULL,
  revision_no INT UNSIGNED NOT NULL DEFAULT 1,
  supersedes_bill_id BIGINT UNSIGNED NULL,
  bill_date TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  due_date DATE NOT NULL,
  subtotal DECIMAL(12,2) NOT NULL DEFAULT 0,
  adjustments DECIMAL(12,2) NOT NULL DEFAULT 0,
  total_amount DECIMAL(12,2) NOT NULL,
  status ENUM('draft','issued','partially_paid','paid','disputed','void') NOT NULL DEFAULT 'draft',
  note TEXT NULL,
  created_by_user_id BIGINT UNSIGNED NOT NULL,
  UNIQUE KEY uq_bill_revision(installation_order_id,revision_no),
  CONSTRAINT fk_bills_order FOREIGN KEY (installation_order_id) REFERENCES installation_orders(installation_order_id),
  CONSTRAINT fk_bills_previous FOREIGN KEY (supersedes_bill_id) REFERENCES bills(bill_id) ON DELETE SET NULL,
  CONSTRAINT fk_bills_creator FOREIGN KEY (created_by_user_id) REFERENCES users(user_id),
  CONSTRAINT chk_bill_amounts CHECK (subtotal >= 0 AND total_amount >= 0),
  INDEX idx_bills_date_status(bill_date,status)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS bill_line_items (
  bill_line_item_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  bill_id BIGINT UNSIGNED NOT NULL,
  description VARCHAR(500) NOT NULL,
  quantity DECIMAL(12,2) NOT NULL DEFAULT 1,
  unit VARCHAR(30) NOT NULL DEFAULT 'each',
  unit_price DECIMAL(12,2) NOT NULL DEFAULT 0,
  line_total DECIMAL(12,2) NOT NULL DEFAULT 0,
  item_type VARCHAR(80) NOT NULL DEFAULT 'other',
  CONSTRAINT fk_bill_items_bill FOREIGN KEY (bill_id) REFERENCES bills(bill_id) ON DELETE CASCADE,
  CONSTRAINT chk_bill_item_values CHECK (quantity >= 0 AND unit_price >= 0 AND ((item_type IN ('discount','credit') AND line_total <= 0) OR (item_type NOT IN ('discount','credit') AND line_total >= 0)))
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS bill_disputes (
  dispute_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  bill_id BIGINT UNSIGNED NOT NULL,
  opened_by_user_id BIGINT UNSIGNED NOT NULL,
  dispute_note TEXT NOT NULL,
  response_note TEXT NULL,
  status ENUM('open','responded','resolved','withdrawn') NOT NULL DEFAULT 'open',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  responded_at TIMESTAMP NULL,
  CONSTRAINT fk_disputes_bill FOREIGN KEY (bill_id) REFERENCES bills(bill_id),
  CONSTRAINT fk_disputes_user FOREIGN KEY (opened_by_user_id) REFERENCES users(user_id),
  INDEX idx_disputes_bill_status(bill_id,status)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS payments (
  payment_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  bill_id BIGINT UNSIGNED NOT NULL,
  payment_method_id BIGINT UNSIGNED NULL,
  provider VARCHAR(60) NOT NULL DEFAULT 'demo',
  provider_transaction_ref VARCHAR(255) NOT NULL,
  amount DECIMAL(12,2) NOT NULL,
  status ENUM('pending','succeeded','failed','refunded') NOT NULL DEFAULT 'pending',
  paid_at TIMESTAMP NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  CONSTRAINT fk_payments_bill FOREIGN KEY (bill_id) REFERENCES bills(bill_id),
  CONSTRAINT fk_payments_method FOREIGN KEY (payment_method_id) REFERENCES payment_methods(payment_method_id) ON DELETE SET NULL,
  CONSTRAINT chk_payment_amount CHECK (amount > 0),
  UNIQUE KEY uq_provider_transaction(provider,provider_transaction_ref),
  INDEX idx_payments_bill_status(bill_id,status), INDEX idx_payments_paid_at(paid_at)
) ENGINE=InnoDB;

-- NOTE: Application services enforce immutable revision history and maximum 5 photos/project.
-- MySQL CHECK constraints cannot enforce a cross-row photo count. The API enforces that rule transactionally.

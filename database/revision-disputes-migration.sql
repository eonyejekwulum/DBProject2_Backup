-- Run this once in the annas_flooring database (phpMyAdmin or MySQL Workbench).
-- Immutable JSON snapshots preserve every saved project/order version.
CREATE TABLE IF NOT EXISTS project_revisions (
  project_revision_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  project_id BIGINT UNSIGNED NOT NULL,
  revision_no INT UNSIGNED NOT NULL,
  changed_by_user_id BIGINT UNSIGNED NOT NULL,
  change_note VARCHAR(500) NULL,
  snapshot_json JSON NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_project_revision(project_id, revision_no),
  CONSTRAINT fk_project_revision_project FOREIGN KEY (project_id) REFERENCES project_requests(project_id),
  CONSTRAINT fk_project_revision_user FOREIGN KEY (changed_by_user_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

CREATE TABLE IF NOT EXISTS order_revisions (
  order_revision_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  installation_order_id BIGINT UNSIGNED NOT NULL,
  revision_no INT UNSIGNED NOT NULL,
  changed_by_user_id BIGINT UNSIGNED NOT NULL,
  change_note VARCHAR(500) NULL,
  snapshot_json JSON NOT NULL,
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  UNIQUE KEY uq_order_revision(installation_order_id, revision_no),
  CONSTRAINT fk_order_revision_order FOREIGN KEY (installation_order_id) REFERENCES installation_orders(installation_order_id),
  CONSTRAINT fk_order_revision_user FOREIGN KEY (changed_by_user_id) REFERENCES users(user_id)
) ENGINE=InnoDB;

ALTER TABLE bill_disputes ADD COLUMN corrected_amount DECIMAL(12,2) NULL AFTER dispute_note;

CREATE TABLE IF NOT EXISTS order_disputes (
  order_dispute_id BIGINT UNSIGNED AUTO_INCREMENT PRIMARY KEY,
  installation_order_id BIGINT UNSIGNED NOT NULL,
  opened_by_user_id BIGINT UNSIGNED NOT NULL,
  original_amount DECIMAL(12,2) NOT NULL,
  corrected_amount DECIMAL(12,2) NOT NULL,
  dispute_note TEXT NOT NULL,
  response_note TEXT NULL,
  status ENUM('open','responded','resolved','withdrawn') NOT NULL DEFAULT 'open',
  created_at TIMESTAMP NOT NULL DEFAULT CURRENT_TIMESTAMP,
  responded_at TIMESTAMP NULL,
  CONSTRAINT fk_order_dispute_order FOREIGN KEY (installation_order_id) REFERENCES installation_orders(installation_order_id),
  CONSTRAINT fk_order_dispute_user FOREIGN KEY (opened_by_user_id) REFERENCES users(user_id),
  CONSTRAINT chk_order_dispute_amounts CHECK (original_amount >= 0 AND corrected_amount >= 0),
  INDEX idx_order_dispute_status(installation_order_id,status)
) ENGINE=InnoDB;

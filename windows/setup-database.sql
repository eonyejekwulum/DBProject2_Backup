-- Run database/schema.sql and then database/seed.sql first in MySQL Workbench.
-- Then run this script as a MySQL administrator. Replace the password.
CREATE USER IF NOT EXISTS 'annas_app'@'127.0.0.1' IDENTIFIED BY 'REPLACE_WITH_A_LONG_RANDOM_PASSWORD';
GRANT SELECT, INSERT, UPDATE, DELETE ON annas_flooring.* TO 'annas_app'@'127.0.0.1';
FLUSH PRIVILEGES;

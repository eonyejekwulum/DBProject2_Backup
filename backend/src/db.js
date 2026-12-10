const mysql = require('mysql2/promise');
require('dotenv').config();
const pool = mysql.createPool({
  host: process.env.DB_HOST || '127.0.0.1', port: Number(process.env.DB_PORT || 3306),
  user: process.env.DB_USER, password: process.env.DB_PASSWORD, database: process.env.DB_NAME || 'annas_flooring',
  waitForConnections: true, connectionLimit: 10, queueLimit: 0, decimalNumbers: true,
  timezone: 'Z', namedPlaceholders: true
});
module.exports = pool;

import mysql from 'mysql2/promise';
import fs from 'fs';
import { config } from './config';

const ca = config.db.caPath.includes('BEGIN CERTIFICATE')
  ? config.db.caPath.trim()
  : fs.readFileSync(config.db.caPath);

export const pool = mysql.createPool({
  host: config.db.host,
  port: config.db.port,
  user: config.db.user,
  password: config.db.password,
  database: config.db.database,
  ssl: { ca },
  waitForConnections: true,
  connectionLimit: 10,
  decimalNumbers: true,
});

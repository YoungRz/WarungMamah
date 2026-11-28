import mysql from 'mysql2/promise';
import fs from 'fs';
import { config } from './config';

const caPath = config.db.caPath?.trim();

const ca = caPath
  ? caPath.includes('BEGIN CERTIFICATE')
    ? caPath
    : fs.readFileSync(caPath)
  : undefined;

export const pool = mysql.createPool({
  host: config.db.host,
  port: config.db.port,
  user: config.db.user,
  password: config.db.password,
  database: config.db.database,
  ssl: {
    ...(ca ? { ca } : {}),
    rejectUnauthorized: false,
  },
  waitForConnections: true,
  connectionLimit: 10,
  decimalNumbers: true,
});
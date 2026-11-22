import 'dotenv/config';
import bcrypt from 'bcryptjs';
import { RowDataPacket } from 'mysql2/promise';
import { pool } from './db';

async function main() {
  const { SEED_NAMA, SEED_EMAIL, SEED_PASSWORD } = process.env;
  if (!SEED_EMAIL || !SEED_PASSWORD) throw new Error('Isi SEED_EMAIL dan SEED_PASSWORD di .env');

  const [ada] = await pool.query<RowDataPacket[]>("SELECT id FROM users WHERE role = 'pemilik'");
  if (ada.length > 0) {
    console.log('Pemilik sudah ada, seed dilewati');
    return;
  }

  const hash = await bcrypt.hash(SEED_PASSWORD, 10);
  await pool.query(
    "INSERT INTO users (nama, gender, lokasi_sekitar, email, password, role) VALUES (?, 'laki-laki', 'Warung', ?, ?, 'pemilik')",
    [SEED_NAMA ?? 'Pemilik Warung', SEED_EMAIL.toLowerCase(), hash]
  );
  console.log('Akun pemilik berhasil dibuat');
}

main()
  .catch((e) => { console.error(e); process.exitCode = 1; })
  .finally(() => pool.end());

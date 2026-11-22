import { Router } from 'express';
import { z } from 'zod';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { RowDataPacket } from 'mysql2/promise';
import { pool } from '../db';
import { config } from '../config';
import { authenticate } from '../middleware/auth';
import { validate } from '../middleware/validate';
import { AppError, asyncHandler, ok } from '../utils';

const router = Router();

// strict: kalo ada yang nyelipin "role" di body, ditolak 400. Register publik = pembeli doang.
const registerSchema = z.object({
  nama: z.string().trim().min(2).max(100),
  gender: z.enum(['laki-laki', 'perempuan']),
  lokasi_sekitar: z.string().trim().min(3).max(255),
  email: z.string().trim().toLowerCase().email(),
  password: z.string().min(6, 'Password minimal 6 karakter').max(72),
}).strict();

const loginSchema = z.object({
  email: z.string().trim().toLowerCase().email(),
  password: z.string().min(1),
});

const profilSchema = z.object({
  nama: z.string().trim().min(2).max(100),
  gender: z.enum(['laki-laki', 'perempuan']),
  lokasi_sekitar: z.string().trim().min(3).max(255),
});

const passwordSchema = z.object({
  password_lama: z.string().min(1),
  password_baru: z.string().min(6, 'Password minimal 6 karakter').max(72),
});

router.post('/register', validate(registerSchema), asyncHandler(async (req, res) => {
  const { nama, gender, lokasi_sekitar, email, password } = req.body;

  const [ada] = await pool.query<RowDataPacket[]>('SELECT id FROM users WHERE email = ?', [email]);
  if (ada.length > 0) throw new AppError(409, 'Email sudah terdaftar');

  const hash = await bcrypt.hash(password, 10);
  await pool.query(
    "INSERT INTO users (nama, gender, lokasi_sekitar, email, password, role) VALUES (?,?,?,?,?,'pembeli')",
    [nama, gender, lokasi_sekitar, email, hash]
  );
  ok(res, null, 'Registrasi berhasil, silakan login', 201);
}));

router.post('/login', validate(loginSchema), asyncHandler(async (req, res) => {
  const { email, password } = req.body;

  const [rows] = await pool.query<RowDataPacket[]>(
    'SELECT id, nama, gender, lokasi_sekitar, email, password, role, is_active FROM users WHERE email = ?',
    [email]
  );
  const user = rows[0];
  if (!user || !(await bcrypt.compare(password, user.password))) {
    throw new AppError(401, 'Email atau password salah');
  }
  if (!user.is_active) throw new AppError(403, 'Akun kamu dinonaktifkan, hubungi pemilik');

  const token = jwt.sign({ id: user.id, role: user.role }, config.jwtSecret, { expiresIn: '7d' });
  const { password: _pw, ...dataUser } = user;
  ok(res, { token, user: dataUser }, 'Login berhasil');
}));

router.get('/me', authenticate, asyncHandler(async (req, res) => {
  const [rows] = await pool.query<RowDataPacket[]>(
    'SELECT id, nama, gender, lokasi_sekitar, email, role, created_at FROM users WHERE id = ?',
    [req.user!.id]
  );
  ok(res, rows[0]);
}));

router.put('/me', authenticate, validate(profilSchema), asyncHandler(async (req, res) => {
  const { nama, gender, lokasi_sekitar } = req.body;
  await pool.query('UPDATE users SET nama = ?, gender = ?, lokasi_sekitar = ? WHERE id = ?', [
    nama, gender, lokasi_sekitar, req.user!.id,
  ]);
  ok(res, null, 'Profil berhasil diperbarui');
}));

router.put('/password', authenticate, validate(passwordSchema), asyncHandler(async (req, res) => {
  const [rows] = await pool.query<RowDataPacket[]>('SELECT password FROM users WHERE id = ?', [req.user!.id]);
  if (!(await bcrypt.compare(req.body.password_lama, rows[0].password))) {
    throw new AppError(400, 'Password lama salah');
  }
  const hash = await bcrypt.hash(req.body.password_baru, 10);
  await pool.query('UPDATE users SET password = ? WHERE id = ?', [hash, req.user!.id]);
  ok(res, null, 'Password berhasil diganti');
}));

export default router;

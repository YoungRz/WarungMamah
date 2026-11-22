import { Router } from 'express';
import { z } from 'zod';
import bcrypt from 'bcryptjs';
import { RowDataPacket, ResultSetHeader } from 'mysql2/promise';
import { pool } from '../db';
import { authenticate, authorize } from '../middleware/auth';
import { validate } from '../middleware/validate';
import { AppError, asyncHandler, ok } from '../utils';

const router = Router();
router.use(authenticate, authorize('pemilik'));

const dasar = {
  nama: z.string().trim().min(2).max(100),
  gender: z.enum(['laki-laki', 'perempuan']),
  lokasi_sekitar: z.string().trim().min(3).max(255),
};

const buatKaryawanSchema = z.object({
  ...dasar,
  email: z.string().trim().toLowerCase().email(),
  password: z.string().min(6, 'Password minimal 6 karakter').max(72),
});

const editKaryawanSchema = z.object({
  ...dasar,
  password: z.string().min(6, 'Password minimal 6 karakter').max(72).optional(),
});

const KOLOM = 'id, nama, gender, lokasi_sekitar, email, role, is_active, created_at';

// ---- KARYAWAN ----
router.get('/karyawan', asyncHandler(async (_req, res) => {
  const [rows] = await pool.query<RowDataPacket[]>(
    `SELECT ${KOLOM} FROM users WHERE role = 'karyawan' ORDER BY nama`
  );
  ok(res, rows.map((r) => ({ ...r, is_active: !!r.is_active })));
}));

router.post('/karyawan', validate(buatKaryawanSchema), asyncHandler(async (req, res) => {
  const { nama, gender, lokasi_sekitar, email, password } = req.body;

  const [ada] = await pool.query<RowDataPacket[]>('SELECT id FROM users WHERE email = ?', [email]);
  if (ada.length > 0) throw new AppError(409, 'Email sudah terdaftar');

  const hash = await bcrypt.hash(password, 10);
  const [r] = await pool.query<ResultSetHeader>(
    "INSERT INTO users (nama, gender, lokasi_sekitar, email, password, role) VALUES (?,?,?,?,?,'karyawan')",
    [nama, gender, lokasi_sekitar, email, hash]
  );
  ok(res, { id: r.insertId }, 'Akun karyawan berhasil dibuat', 201);
}));

router.put('/karyawan/:id', validate(editKaryawanSchema), asyncHandler(async (req, res) => {
  const { nama, gender, lokasi_sekitar, password } = req.body;
  const hash = password ? await bcrypt.hash(password, 10) : null;

  const [r] = await pool.query<ResultSetHeader>(
    `UPDATE users SET nama = ?, gender = ?, lokasi_sekitar = ?, password = COALESCE(?, password)
     WHERE id = ? AND role = 'karyawan'`,
    [nama, gender, lokasi_sekitar, hash, Number(req.params.id)]
  );
  if (r.affectedRows === 0) throw new AppError(404, 'Karyawan tidak ditemukan');
  ok(res, null, 'Data karyawan berhasil diperbarui');
}));

// nonaktifin, bukan hapus (pesanan lama masih nunjuk ke karyawan ini)
router.patch('/karyawan/:id/aktif', validate(z.object({ is_active: z.boolean() })), asyncHandler(async (req, res) => {
  const [r] = await pool.query<ResultSetHeader>(
    "UPDATE users SET is_active = ? WHERE id = ? AND role = 'karyawan'",
    [req.body.is_active, Number(req.params.id)]
  );
  if (r.affectedRows === 0) throw new AppError(404, 'Karyawan tidak ditemukan');
  ok(res, null, req.body.is_active ? 'Karyawan diaktifkan' : 'Karyawan dinonaktifkan');
}));

// ---- PEMBELI ----
router.get('/pembeli', asyncHandler(async (_req, res) => {
  const [rows] = await pool.query<RowDataPacket[]>(
    `SELECT ${KOLOM} FROM users WHERE role = 'pembeli' ORDER BY created_at DESC`
  );
  ok(res, rows.map((r) => ({ ...r, is_active: !!r.is_active })));
}));

// pembeli yang sudah punya pesanan gagal dihapus (409)
router.delete('/pembeli/:id', asyncHandler(async (req, res) => {
  const [r] = await pool.query<ResultSetHeader>(
    "DELETE FROM users WHERE id = ? AND role = 'pembeli'", [Number(req.params.id)]
  );
  if (r.affectedRows === 0) throw new AppError(404, 'Pembeli tidak ditemukan');
  ok(res, null, 'Akun pembeli berhasil dihapus');
}));

export default router;

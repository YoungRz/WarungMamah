import { Router } from 'express';
import { z } from 'zod';
import { RowDataPacket, ResultSetHeader } from 'mysql2/promise';
import { pool } from '../db';
import { authenticate, authorize } from '../middleware/auth';
import { validate } from '../middleware/validate';
import { AppError, asyncHandler, ok } from '../utils';

const router = Router();
const kategoriSchema = z.object({ nama_kategori: z.string().trim().min(2).max(50) });

router.get('/', authenticate, asyncHandler(async (_req, res) => {
  const [rows] = await pool.query<RowDataPacket[]>('SELECT * FROM kategori ORDER BY nama_kategori');
  ok(res, rows);
}));

router.post('/', authenticate, authorize('pemilik'), validate(kategoriSchema), asyncHandler(async (req, res) => {
  const [r] = await pool.query<ResultSetHeader>('INSERT INTO kategori (nama_kategori) VALUES (?)', [
    req.body.nama_kategori,
  ]);
  ok(res, { id_kategori: r.insertId }, 'Kategori berhasil ditambahkan', 201);
}));

router.put('/:id', authenticate, authorize('pemilik'), validate(kategoriSchema), asyncHandler(async (req, res) => {
  const [r] = await pool.query<ResultSetHeader>(
    'UPDATE kategori SET nama_kategori = ? WHERE id_kategori = ?',
    [req.body.nama_kategori, Number(req.params.id)]
  );
  if (r.affectedRows === 0) throw new AppError(404, 'Kategori tidak ditemukan');
  ok(res, null, 'Kategori berhasil diperbarui');
}));

router.delete('/:id', authenticate, authorize('pemilik'), asyncHandler(async (req, res) => {
  const [r] = await pool.query<ResultSetHeader>('DELETE FROM kategori WHERE id_kategori = ?', [
    Number(req.params.id),
  ]);
  if (r.affectedRows === 0) throw new AppError(404, 'Kategori tidak ditemukan');
  ok(res, null, 'Kategori berhasil dihapus');
}));

export default router;

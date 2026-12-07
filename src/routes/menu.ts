import { Router, Request } from 'express';
import { z } from 'zod';
import { RowDataPacket, ResultSetHeader } from 'mysql2/promise';
import { pool } from '../db';
import { authenticate, authorize } from '../middleware/auth';
import { validate } from '../middleware/validate';
import { upload, hapusFile } from '../middleware/upload';
import { AppError, asyncHandler, ok } from '../utils';

const router = Router();

// form-data dikirim sebagai string. Jangan pake z.coerce.boolean, karena "false" malah jadi true.
const menuSchema = z.object({
  id_kategori: z.coerce.number().int().positive(),
  nama_menu: z.string().trim().min(2).max(150),
  deskripsi: z.string().trim().optional(),
  harga: z.coerce.number().positive(),
  stok: z.coerce.number().int().min(0).max(999999999).default(20),
  is_tersedia: z
    .enum(['true', 'false'])
    .default('true')
    .transform((v) => v === 'true'),
});

function hapusFileAman(namaFile?: string | null) {
  if (!namaFile) return;
  try {
    hapusFile(namaFile);
  } catch {
    // Abaikan jika file sudah terhapus atau tidak ada di /tmp/uploads
  }
}

function bangunGambarUrl(req: Request, gambar?: string | null): string | null {
  const raw = (gambar ?? '').trim();
  if (!raw) return null;
  if (raw.startsWith('http://') || raw.startsWith('https://')) {
    return raw;
  }

  const forwardedProto = req.header('x-forwarded-proto')?.split(',')[0]?.trim();
  const protocol = forwardedProto || (process.env.VERCEL ? 'https' : req.protocol);
  const host = req.get('host');
  if (!host) return null;

  let cleanPath = raw.startsWith('/') ? raw : `/${raw}`;
  if (!cleanPath.startsWith('/uploads/')) {
    cleanPath = `/uploads${cleanPath}`;
  }

  return `${protocol}://${host}${cleanPath}`;
}

const format = (req: Request, row: RowDataPacket) => ({
  ...row,
  stok: row.stok !== undefined && row.stok !== null ? Number(row.stok) : 0,
  is_tersedia: !!row.is_tersedia,
  gambar_url: bangunGambarUrl(req, row.gambar),
});

const SELECT_MENU = `
  SELECT m.*, k.nama_kategori
  FROM menu m JOIN kategori k ON k.id_kategori = m.id_kategori`;

router.get(
  '/',
  authenticate,
  asyncHandler(async (req, res) => {
    const { q, id_kategori, tersedia } = req.query;
    const page = Math.max(Number(req.query.page) || 1, 1);
    const limit = Math.min(Number(req.query.limit) || 50, 100);

    const where: string[] = [];
    const params: unknown[] = [];
    if (q) {
      where.push('m.nama_menu LIKE ?');
      params.push(`%${q}%`);
    }
    if (id_kategori) {
      where.push('m.id_kategori = ?');
      params.push(Number(id_kategori));
    }
    if (tersedia === 'true') where.push('m.is_tersedia = TRUE');

    const [rows] = await pool.query<RowDataPacket[]>(
      `${SELECT_MENU} ${where.length ? 'WHERE ' + where.join(' AND ') : ''}
     ORDER BY k.nama_kategori, m.nama_menu LIMIT ? OFFSET ?`,
      [...params, limit, (page - 1) * limit]
    );
    ok(res, rows.map((r) => format(req, r)));
  })
);

router.get(
  '/:id',
  authenticate,
  asyncHandler(async (req, res) => {
    const [rows] = await pool.query<RowDataPacket[]>(
      `${SELECT_MENU} WHERE m.id_menu = ?`,
      [Number(req.params.id)]
    );
    if (rows.length === 0) throw new AppError(404, 'Menu tidak ditemukan');
    ok(res, format(req, rows[0]));
  })
);

// field file di form-data namanya: gambar
router.post(
  '/',
  authenticate,
  authorize('pemilik'),
  upload.single('gambar'),
  asyncHandler(async (req, res) => {
    try {
      const d = menuSchema.parse(req.body);
      const tersediaFinal = d.stok <= 0 ? false : d.is_tersedia;

      let r: ResultSetHeader;
      try {
        const [resInsert] = await pool.query<ResultSetHeader>(
          `INSERT INTO menu (id_kategori, nama_menu, deskripsi, harga, stok, is_tersedia, gambar)
           VALUES (?,?,?,?,?,?,?)`,
          [
            d.id_kategori,
            d.nama_menu,
            d.deskripsi ?? null,
            d.harga,
            d.stok,
            tersediaFinal,
            req.file?.filename ?? null,
          ]
        );
        r = resInsert;
      } catch (dbErr: any) {
        if (dbErr?.code === 'ER_BAD_FIELD_ERROR') {
          const [resFallback] = await pool.query<ResultSetHeader>(
            `INSERT INTO menu (id_kategori, nama_menu, deskripsi, harga, is_tersedia, gambar)
             VALUES (?,?,?,?,?,?)`,
            [
              d.id_kategori,
              d.nama_menu,
              d.deskripsi ?? null,
              d.harga,
              tersediaFinal,
              req.file?.filename ?? null,
            ]
          );
          r = resFallback;
        } else {
          throw dbErr;
        }
      }

      ok(
        res,
        { id_menu: r.insertId, stok: d.stok, is_tersedia: tersediaFinal },
        'Menu berhasil ditambahkan',
        201
      );
    } catch (err) {
      hapusFileAman(req.file?.filename);
      throw err;
    }
  })
);

router.put(
  '/:id',
  authenticate,
  authorize('pemilik'),
  upload.single('gambar'),
  asyncHandler(async (req, res) => {
    try {
      const id = Number(req.params.id);
      const d = menuSchema.parse(req.body);
      const tersediaFinal = d.stok <= 0 ? false : d.is_tersedia;

      const [rows] = await pool.query<RowDataPacket[]>(
        'SELECT gambar FROM menu WHERE id_menu = ?',
        [id]
      );
      if (rows.length === 0) throw new AppError(404, 'Menu tidak ditemukan');

      try {
        await pool.query(
          `UPDATE menu SET id_kategori=?, nama_menu=?, deskripsi=?, harga=?, stok=?, is_tersedia=?, gambar=?
           WHERE id_menu=?`,
          [
            d.id_kategori,
            d.nama_menu,
            d.deskripsi ?? null,
            d.harga,
            d.stok,
            tersediaFinal,
            req.file?.filename ?? rows[0].gambar,
            id,
          ]
        );
      } catch (dbErr: any) {
        if (dbErr?.code === 'ER_BAD_FIELD_ERROR') {
          await pool.query(
            `UPDATE menu SET id_kategori=?, nama_menu=?, deskripsi=?, harga=?, is_tersedia=?, gambar=?
             WHERE id_menu=?`,
            [
              d.id_kategori,
              d.nama_menu,
              d.deskripsi ?? null,
              d.harga,
              tersediaFinal,
              req.file?.filename ?? rows[0].gambar,
              id,
            ]
          );
        } else {
          throw dbErr;
        }
      }

      if (req.file) hapusFileAman(rows[0].gambar);
      ok(res, null, 'Menu berhasil diperbarui');
    } catch (err) {
      hapusFileAman(req.file?.filename);
      throw err;
    }
  })
);

// pemilik DAN karyawan boleh nandain menu habis/tersedia
router.patch(
  '/:id/tersedia',
  authenticate,
  authorize('pemilik', 'karyawan'),
  validate(z.object({ is_tersedia: z.boolean() })),
  asyncHandler(async (req, res) => {
    const [r] = await pool.query<ResultSetHeader>(
      'UPDATE menu SET is_tersedia = ? WHERE id_menu = ?',
      [req.body.is_tersedia, Number(req.params.id)]
    );
    if (r.affectedRows === 0) throw new AppError(404, 'Menu tidak ditemukan');
    ok(
      res,
      null,
      req.body.is_tersedia ? 'Menu ditandai tersedia' : 'Menu ditandai habis'
    );
  })
);

router.delete(
  '/:id',
  authenticate,
  authorize('pemilik'),
  asyncHandler(async (req, res) => {
    const id = Number(req.params.id);
    const [rows] = await pool.query<RowDataPacket[]>(
      'SELECT gambar FROM menu WHERE id_menu = ?',
      [id]
    );
    if (rows.length === 0) throw new AppError(404, 'Menu tidak ditemukan');

    // menu yang pernah dipesan gagal di sini (409). Tandai habis aja.
    await pool.query('DELETE FROM menu WHERE id_menu = ?', [id]);
    hapusFileAman(rows[0].gambar);
    ok(res, null, 'Menu berhasil dihapus');
  })
);

export default router;
import { Router } from 'express';
import { z } from 'zod';
import bcrypt from 'bcryptjs';
import jwt from 'jsonwebtoken';
import { RowDataPacket, ResultSetHeader } from 'mysql2/promise';
import { config } from '../config';
import { pool } from '../db';
import { authenticate } from '../middleware/auth';
import { validate } from '../middleware/validate';
import { upload, hapusFile } from '../middleware/upload';
import { AppError, asyncHandler, ok } from '../utils';

const router = Router();

const loginSchema = z.object({
  email: z.string().trim().toLowerCase().email(),
  password: z.string().min(1),
});

const registerSchema = z.object({
  nama: z.string().trim().min(2, 'Nama minimal 2 karakter').max(120),
  email: z.string().trim().toLowerCase().email('Format email tidak valid'),
  password: z.string().min(6, 'Password minimal 6 karakter').max(128),
  gender: z.string().trim().max(30).optional().nullable(),
  lokasi_sekitar: z.string().trim().max(150).optional().nullable(),
});

const formatUser = (user: RowDataPacket) => ({
  id: user.id,
  nama: user.nama,
  email: user.email,
  role: user.role,
  gender: user.gender ?? null,
  lokasi_sekitar: user.lokasi_sekitar ?? null,
  foto_url: user.foto_url ?? null,
});

router.post(
  '/register',
  validate(registerSchema),
  asyncHandler(async (req, res) => {
    const { nama, email, password, gender, lokasi_sekitar } = req.body;

    const [existing] = await pool.query<RowDataPacket[]>(
      'SELECT id FROM users WHERE email = ? LIMIT 1',
      [email]
    );

    if (existing.length > 0) {
      throw new AppError(409, 'Email sudah terdaftar');
    }

    const hashedPassword = await bcrypt.hash(password, 10);
    const roleDefault = 'pembeli';

    const [result] = await pool.query<ResultSetHeader>(
      `INSERT INTO users (nama, email, password, role, gender, lokasi_sekitar)
       VALUES (?, ?, ?, ?, ?, ?)`,
      [
        nama,
        email,
        hashedPassword,
        roleDefault,
        gender && gender.length > 0 ? gender : null,
        lokasi_sekitar && lokasi_sekitar.length > 0 ? lokasi_sekitar : null,
      ]
    );

    const [rows] = await pool.query<RowDataPacket[]>(
      'SELECT * FROM users WHERE id = ? LIMIT 1',
      [result.insertId]
    );

    const user = rows[0];
    const token = jwt.sign(
      { id: user.id, role: user.role },
      config.jwtSecret,
      { expiresIn: '7d' }
    );

    ok(
      res,
      {
        token,
        user: formatUser(user),
      },
      'Registrasi berhasil',
      201
    );
  })
);

router.post(
  '/login',
  validate(loginSchema),
  asyncHandler(async (req, res) => {
    const { email, password } = req.body;

    const [rows] = await pool.query<RowDataPacket[]>(
      'SELECT * FROM users WHERE email = ? LIMIT 1',
      [email]
    );

    if (rows.length === 0) {
      throw new AppError(401, 'Email atau password salah');
    }

    const user = rows[0];
    if (user.is_active !== undefined && !user.is_active) {
      throw new AppError(401, 'Akun sudah dinonaktifkan');
    }

    const cocok = await bcrypt.compare(password, String(user.password));
    if (!cocok) {
      throw new AppError(401, 'Email atau password salah');
    }

    const token = jwt.sign(
      { id: user.id, role: user.role },
      config.jwtSecret,
      { expiresIn: '7d' }
    );

    ok(
      res,
      {
        token,
        user: formatUser(user),
      },
      'Login berhasil'
    );
  })
);

router.put(
  '/profile',
  authenticate,
  upload.single('foto'),
  asyncHandler(async (req, res) => {
    const userId = req.user!.id;
    const nama = typeof req.body?.nama === 'string' ? req.body.nama.trim() : '';

    try {
      if (!req.file && !nama) {
        throw new AppError(400, 'Tidak ada data profil yang diperbarui');
      }

      const [existingRows] = await pool.query<RowDataPacket[]>(
        'SELECT * FROM users WHERE id = ? LIMIT 1',
        [userId]
      );
      if (existingRows.length === 0) {
        throw new AppError(404, 'User tidak ditemukan');
      }

      const fotoLama = existingRows[0]?.foto_url as string | undefined;

      if (req.file) {
        const fotoUrl = `/uploads/${req.file.filename}`;
        if (nama) {
          await pool.query<ResultSetHeader>(
            'UPDATE users SET nama = ?, foto_url = ? WHERE id = ?',
            [nama, fotoUrl, userId]
          );
        } else {
          await pool.query<ResultSetHeader>(
            'UPDATE users SET foto_url = ? WHERE id = ?',
            [fotoUrl, userId]
          );
        }

        if (fotoLama && fotoLama.startsWith('/uploads/')) {
          hapusFile(fotoLama.replace('/uploads/', ''));
        }
      } else if (nama) {
        await pool.query<ResultSetHeader>(
          'UPDATE users SET nama = ? WHERE id = ?',
          [nama, userId]
        );
      }

      const [rows] = await pool.query<RowDataPacket[]>(
        'SELECT * FROM users WHERE id = ? LIMIT 1',
        [userId]
      );

      ok(res, formatUser(rows[0]), 'Profil berhasil diperbarui');
    } catch (err) {
      if (req.file) {
        hapusFile(req.file.filename);
      }
      throw err;
    }
  })
);

export default router;
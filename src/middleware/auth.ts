import { Request, Response, NextFunction } from 'express';
import jwt from 'jsonwebtoken';
import { RowDataPacket } from 'mysql2/promise';
import { config } from '../config';
import { pool } from '../db';
import { AppError, Role } from '../utils';

export const authenticate = async (
  req: Request,
  _res: Response,
  next: NextFunction
) => {
  const header = req.headers.authorization;
  if (!header?.startsWith('Bearer ')) {
    return next(new AppError(401, 'Silakan login terlebih dahulu'));
  }

  let id: number;
  try {
    const payload = jwt.verify(header.slice(7), config.jwtSecret) as { id: number };
    id = payload.id;
  } catch {
    return next(new AppError(401, 'Token tidak valid atau sudah kedaluwarsa'));
  }

  try {
    const [rows] = await pool.query<RowDataPacket[]>(
      'SELECT id, role, is_active FROM users WHERE id = ?',
      [id]
    );
    if (rows.length === 0 || !rows[0].is_active) {
      return next(new AppError(401, 'Akun tidak ditemukan atau sudah dinonaktifkan'));
    }
    req.user = { id: rows[0].id, role: rows[0].role };
    next();
  } catch (err) {
    next(err);
  }
};

export const authorize =
  (...roles: Role[]) =>
  (req: Request, _res: Response, next: NextFunction) => {
    if (!req.user || !roles.includes(req.user.role)) {
      return next(new AppError(403, 'Kamu tidak punya akses ke fitur ini'));
    }
    next();
  };
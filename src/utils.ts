import { Request, Response, NextFunction, RequestHandler } from 'express';

export type Role = 'pemilik' | 'karyawan' | 'pembeli';

export class AppError extends Error {
  constructor(public status: number, message: string) {
    super(message);
  }
}

export const ok = (res: Response, data: unknown = null, message = 'Berhasil', status = 200) =>
  res.status(status).json({ success: true, message, data });

export const asyncHandler =
  (fn: (req: Request, res: Response, next: NextFunction) => Promise<unknown>): RequestHandler =>
  (req, res, next) => {
    fn(req, res, next).catch(next);
  };

// tanggal versi WIB (server Aiven jalan di UTC)
export const tglWIB = (kolom: string) => `DATE(CONVERT_TZ(${kolom}, '+00:00', '+07:00'))`;
export const hariIniWIB = `DATE(CONVERT_TZ(UTC_TIMESTAMP(), '+00:00', '+07:00'))`;

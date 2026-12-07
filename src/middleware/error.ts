import { ErrorRequestHandler } from 'express';
import { ZodError } from 'zod';
import multer from 'multer';
import { AppError } from '../utils';

export const errorHandler: ErrorRequestHandler = (err, _req, res, _next) => {
  if (err instanceof AppError) {
    res.status(err.status).json({ success: false, message: err.message });
    return;
  }
  if (err instanceof ZodError) {
    const errors = err.issues.map((i) => `${i.path.join('.')}: ${i.message}`);
    res.status(400).json({
      success: false,
      message: errors[0] || 'Validasi gagal',
      errors,
    });
    return;
  }
  if (err instanceof multer.MulterError) {
    const message =
      err.code === 'LIMIT_FILE_SIZE'
        ? 'Ukuran gambar maksimal 2MB'
        : 'Upload gambar gagal';
    res.status(400).json({ success: false, message });
    return;
  }
  if (err?.type === 'entity.parse.failed') {
    res.status(400).json({ success: false, message: 'Format JSON tidak valid' });
    return;
  }
  // error dari MySQL
  if (err?.code === 'ER_DUP_ENTRY') {
    res.status(409).json({ success: false, message: 'Data sudah ada (duplikat)' });
    return;
  }
  if (err?.code === 'ER_ROW_IS_REFERENCED_2') {
    res.status(409).json({
      success: false,
      message: 'Data masih dipakai data lain, tidak bisa dihapus',
    });
    return;
  }
  if (err?.code === 'ER_NO_REFERENCED_ROW_2') {
    res.status(400).json({
      success: false,
      message: 'Data referensi tidak ditemukan (cek id kategori)',
    });
    return;
  }

  console.error(err);
  res.status(500).json({ success: false, message: 'Terjadi kesalahan pada server' });
};
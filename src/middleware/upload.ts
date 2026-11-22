import multer from 'multer';
import path from 'path';
import fs from 'fs';
import crypto from 'crypto';
import { AppError } from '../utils';

export const UPLOAD_DIR = path.join(process.cwd(), 'uploads');
fs.mkdirSync(UPLOAD_DIR, { recursive: true });

const ekstensi: Record<string, string> = {
  'image/jpeg': '.jpg',
  'image/png': '.png',
  'image/webp': '.webp',
};

export const upload = multer({
  storage: multer.diskStorage({
    destination: UPLOAD_DIR,
    // nama file dibikin sendiri, nama asli dari user gak dipake
    filename: (_req, file, cb) =>
      cb(null, `${Date.now()}-${crypto.randomBytes(6).toString('hex')}${ekstensi[file.mimetype]}`),
  }),
  limits: { fileSize: 2 * 1024 * 1024 }, // 2MB
  fileFilter: (_req, file, cb) =>
    ekstensi[file.mimetype]
      ? cb(null, true)
      : cb(new AppError(400, 'File harus berupa gambar JPG, PNG, atau WEBP')),
});

export const hapusFile = (nama?: string | null) => {
  if (nama) fs.unlink(path.join(UPLOAD_DIR, nama), () => {});
};

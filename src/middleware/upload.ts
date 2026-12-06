import fs from 'fs';
import os from 'os';
import path from 'path';
import multer from 'multer';

const isVercel = Boolean(process.env.VERCEL);

export const UPLOAD_DIR = isVercel
  ? path.join(os.tmpdir(), 'uploads')
  : path.join(process.cwd(), 'uploads');

try {
  if (!fs.existsSync(UPLOAD_DIR)) {
    fs.mkdirSync(UPLOAD_DIR, { recursive: true });
  }
} catch {
  // Abaikan jika gagal membuat folder saat startup
}

const storage = multer.diskStorage({
  destination: (_req, _file, cb) => {
    try {
      if (!fs.existsSync(UPLOAD_DIR)) {
        fs.mkdirSync(UPLOAD_DIR, { recursive: true });
      }
    } catch {
      // Fallback ke os.tmpdir() di Vercel
    }
    cb(null, UPLOAD_DIR);
  },
  filename: (_req, file, cb) => {
    const ext = path.extname(file.originalname || '').toLowerCase();
    const safeExt = ext && ext.length <= 10 ? ext : '.jpg';
    const uniqueName = `${Date.now()}-${Math.round(Math.random() * 1e9)}${safeExt}`;
    cb(null, uniqueName);
  },
});

export const upload = multer({ storage });

export function hapusFile(fileOrPath?: string | null): void {
  const raw = (fileOrPath ?? '').trim();
  if (!raw || raw.startsWith('http://') || raw.startsWith('https://')) {
    return;
  }

  const fileName = path.basename(raw);
  if (!fileName) return;

  const targetPath = path.join(UPLOAD_DIR, fileName);
  try {
    if (fs.existsSync(targetPath)) {
      fs.unlinkSync(targetPath);
    }
  } catch {
    // Abaikan jika file sudah tidak ada
  }
}
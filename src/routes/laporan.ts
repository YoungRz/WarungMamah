import { Router } from 'express';
import { RowDataPacket } from 'mysql2/promise';
import { pool } from '../db';
import { authenticate, authorize } from '../middleware/auth';
import { AppError, asyncHandler, ok, tglWIB, hariIniWIB } from '../utils';

const router = Router();

// GET /laporan/harian?tanggal=2026-11-18  (kosong = hari ini, WIB)
router.get('/harian', authenticate, authorize('pemilik'), asyncHandler(async (req, res) => {
  let tanggal: string | null = null;
  if (req.query.tanggal) {
    tanggal = String(req.query.tanggal);
    if (!/^\d{4}-\d{2}-\d{2}$/.test(tanggal)) throw new AppError(400, 'Format tanggal harus YYYY-MM-DD');
  }
  const target = `COALESCE(?, ${hariIniWIB})`;

  const [ringkasan] = await pool.query<RowDataPacket[]>(
    `SELECT COUNT(*) AS total_pesanan,
            COALESCE(SUM(status = 'selesai'), 0) AS pesanan_selesai,
            COALESCE(SUM(status = 'dibatalkan'), 0) AS pesanan_dibatalkan,
            COALESCE(SUM(CASE WHEN status = 'selesai' THEN total_harga ELSE 0 END), 0) AS omzet
     FROM pesanan WHERE ${tglWIB('created_at')} = ${target}`,
    [tanggal]
  );

  const [terlaris] = await pool.query<RowDataPacket[]>(
    `SELECT m.id_menu, m.nama_menu, SUM(d.jumlah) AS terjual
     FROM detail_pesanan d
     JOIN pesanan p ON p.id_pesanan = d.id_pesanan
     JOIN menu m ON m.id_menu = d.id_menu
     WHERE p.status = 'selesai' AND ${tglWIB('p.created_at')} = ${target}
     GROUP BY m.id_menu, m.nama_menu
     ORDER BY terjual DESC LIMIT 5`,
    [tanggal]
  );

  const [perKaryawan] = await pool.query<RowDataPacket[]>(
    `SELECT u.id, u.nama, COUNT(*) AS pesanan_selesai
     FROM pesanan p JOIN users u ON u.id = p.diproses_oleh
     WHERE p.status = 'selesai' AND u.role = 'karyawan' AND ${tglWIB('p.created_at')} = ${target}
     GROUP BY u.id, u.nama
     ORDER BY pesanan_selesai DESC`,
    [tanggal]
  );

  const r = ringkasan[0];
  ok(res, {
    tanggal: tanggal ?? 'hari ini',
    total_pesanan: Number(r.total_pesanan),
    pesanan_selesai: Number(r.pesanan_selesai),
    pesanan_dibatalkan: Number(r.pesanan_dibatalkan),
    omzet: Number(r.omzet),
    menu_terlaris: terlaris.map((t) => ({ ...t, terjual: Number(t.terjual) })),
    per_karyawan: perKaryawan,
  });
}));

export default router;

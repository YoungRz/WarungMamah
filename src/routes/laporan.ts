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
    if (!/^\d{4}-\d{2}-\d{2}$/.test(tanggal)) {
      throw new AppError(400, 'Format tanggal harus YYYY-MM-DD');
    }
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
    `SELECT m.id_menu, m.nama_menu, COALESCE(SUM(d.jumlah), 0) AS terjual
     FROM detail_pesanan d
     JOIN pesanan p ON p.id_pesanan = d.id_pesanan
     JOIN menu m ON m.id_menu = d.id_menu
     WHERE p.status = 'selesai' AND ${tglWIB('p.created_at')} = ${target}
     GROUP BY m.id_menu, m.nama_menu
     ORDER BY terjual DESC LIMIT 5`,
    [tanggal]
  );

  // Tetap pertahankan per_karyawan untuk kompatibilitas existing
  const [perKaryawan] = await pool.query<RowDataPacket[]>(
    `SELECT u.id, u.nama, COUNT(*) AS pesanan_selesai
     FROM pesanan p JOIN users u ON u.id = p.diproses_oleh
     WHERE p.status = 'selesai' AND u.role = 'karyawan' AND ${tglWIB('p.created_at')} = ${target}
     GROUP BY u.id, u.nama
     ORDER BY pesanan_selesai DESC`,
    [tanggal]
  );

  // Mencakup karyawan maupun pemilik yang memproses pesanan saat karyawan absen
  const [perPemroses] = await pool.query<RowDataPacket[]>(
    `SELECT u.id, u.nama, u.role, COUNT(*) AS pesanan_selesai
     FROM pesanan p JOIN users u ON u.id = p.diproses_oleh
     WHERE p.status = 'selesai' AND u.role IN ('karyawan', 'pemilik') AND ${tglWIB('p.created_at')} = ${target}
     GROUP BY u.id, u.nama, u.role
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
    ada_karyawan: perKaryawan.length > 0,
    menu_terlaris: terlaris.map((t) => ({ ...t, terjual: Number(t.terjual) })),
    per_karyawan: perKaryawan.map((k) => ({ ...k, pesanan_selesai: Number(k.pesanan_selesai) })),
    per_pemroses: perPemroses.map((p) => ({ ...p, pesanan_selesai: Number(p.pesanan_selesai) })),
  });
}));

// POST /laporan/harian — Pemilik bisa bikin/merekap laporan harian saat karyawan berhalangan
router.post('/harian', authenticate, authorize('karyawan', 'pemilik'), asyncHandler(async (req: any, res) => {
  const pembuatId = req.user?.id;
  const pembuatRole = req.user?.role;
  const tanggalInput = req.body?.tanggal ? String(req.body.tanggal) : null;
  const catatan = String(req.body?.catatan ?? '').trim();
  const pengeluaran = Number(req.body?.pengeluaran ?? 0);

  if (tanggalInput && !/^\d{4}-\d{2}-\d{2}$/.test(tanggalInput)) {
    throw new AppError(400, 'Format tanggal harus YYYY-MM-DD');
  }
  if (Number.isNaN(pengeluaran) || pengeluaran < 0) {
    throw new AppError(400, 'Pengeluaran harus berupa angka >= 0');
  }

  const target = tanggalInput ? '?' : hariIniWIB;
  const params = tanggalInput ? [tanggalInput] : [];

  const [ringkasan] = await pool.query<RowDataPacket[]>(
    `SELECT COUNT(*) AS total_pesanan,
            COALESCE(SUM(status = 'selesai'), 0) AS pesanan_selesai,
            COALESCE(SUM(status = 'dibatalkan'), 0) AS pesanan_dibatalkan,
            COALESCE(SUM(CASE WHEN status = 'selesai' THEN total_harga ELSE 0 END), 0) AS omzet
     FROM pesanan WHERE ${tglWIB('created_at')} = ${target}`,
    params
  );

  const r = ringkasan[0];
  const omzet = Number(r.omzet);

  ok(res, {
    dibuat_oleh: pembuatId,
    role_pembuat: pembuatRole,
    catatan_mode: pembuatRole === 'pemilik'
      ? 'Dibuat langsung oleh pemilik (karyawan berhalangan/tidak bertugas)'
      : 'Dibuat oleh karyawan',
    tanggal: tanggalInput ?? 'hari ini',
    total_pesanan: Number(r.total_pesanan),
    pesanan_selesai: Number(r.pesanan_selesai),
    pesanan_dibatalkan: Number(r.pesanan_dibatalkan),
    omzet,
    pengeluaran,
    perkiraan_profit: omzet - pengeluaran,
    catatan,
  });
}));

// GET /laporan/statistik?periode=hari_ini|bulan_ini|semua
router.get('/statistik', authenticate, authorize('pemilik'), asyncHandler(async (req, res) => {
  const periode = String(req.query.periode || 'semua');
  if (!['hari_ini', 'bulan_ini', 'semua'].includes(periode)) {
    throw new AppError(400, 'Periode harus hari_ini, bulan_ini, atau semua');
  }

  let filterWaktu = '';
  if (periode === 'hari_ini') {
    filterWaktu = `AND ${tglWIB('p.created_at')} = ${hariIniWIB}`;
  } else if (periode === 'bulan_ini') {
    filterWaktu = `AND DATE_FORMAT(${tglWIB('p.created_at')}, '%Y-%m') = DATE_FORMAT(${hariIniWIB}, '%Y-%m')`;
  }

  const [ringkasan] = await pool.query<RowDataPacket[]>(
    `SELECT COUNT(DISTINCT p.id_pesanan) AS total_transaksi,
            COALESCE(SUM(d.jumlah), 0) AS total_item_terjual,
            COALESCE(SUM(d.jumlah * d.harga_satuan), 0) AS total_omzet
     FROM pesanan p
     JOIN detail_pesanan d ON d.id_pesanan = p.id_pesanan
     WHERE p.status = 'selesai' ${filterWaktu}`
  );

  const [rincianMenu] = await pool.query<RowDataPacket[]>(
    `SELECT m.id_menu,
            m.nama_menu,
            COALESCE(SUM(d.jumlah), 0) AS jumlah_terjual,
            COALESCE(SUM(d.jumlah * d.harga_satuan), 0) AS pendapatan
     FROM detail_pesanan d
     JOIN pesanan p ON p.id_pesanan = d.id_pesanan
     JOIN menu m ON m.id_menu = d.id_menu
     WHERE p.status = 'selesai' ${filterWaktu}
     GROUP BY m.id_menu, m.nama_menu
     ORDER BY jumlah_terjual DESC, pendapatan DESC`
  );

  const r = ringkasan[0] || {};
  const totalOmzet = Number(r.total_omzet ?? 0);

  ok(res, {
    periode,
    total_transaksi: Number(r.total_transaksi ?? 0),
    total_item_terjual: Number(r.total_item_terjual ?? 0),
    total_omzet: totalOmzet,
    total_profit: totalOmzet,
    rincian_menu: rincianMenu.map((item) => ({
      id_menu: Number(item.id_menu),
      nama_menu: String(item.nama_menu),
      jumlah_terjual: Number(item.jumlah_terjual),
      pendapatan: Number(item.pendapatan),
    })),
  });
}));

export default router;
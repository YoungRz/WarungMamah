import { Router } from 'express';
import { z } from 'zod';
import { RowDataPacket, ResultSetHeader } from 'mysql2/promise';
import { pool } from '../db';
import { authenticate, authorize } from '../middleware/auth';
import { validate } from '../middleware/validate';
import { AppError, asyncHandler, ok } from '../utils';

const router = Router();

const tambahStatistikSchema = z.object({
  id_menu: z.coerce.number().int().positive(),
  jumlah_terjual: z.coerce.number().int().positive(),
  catatan: z.string().trim().max(255).optional().nullable(),
});

async function pastikanTabelStatistikManual() {
  await pool.query(`
    CREATE TABLE IF NOT EXISTS catatan_statistik (
      id_statistik INT AUTO_INCREMENT PRIMARY KEY,
      id_menu INT NOT NULL,
      dibuat_oleh INT NULL,
      jumlah_terjual INT NOT NULL,
      harga_satuan DECIMAL(12,2) NOT NULL,
      catatan VARCHAR(255) NULL,
      created_at TIMESTAMP DEFAULT CURRENT_TIMESTAMP,
      INDEX idx_catatan_statistik_created_at (created_at),
      INDEX idx_catatan_statistik_menu (id_menu),
      CONSTRAINT fk_catatan_statistik_menu FOREIGN KEY (id_menu) REFERENCES menu(id_menu)
    )
  `);
}

router.post(
  '/',
  authenticate,
  authorize('pemilik'),
  validate(tambahStatistikSchema),
  asyncHandler(async (req, res) => {
    await pastikanTabelStatistikManual();

    const { id_menu, jumlah_terjual, catatan } = req.body;
    const [menuRows] = await pool.query<RowDataPacket[]>(
      'SELECT id_menu, harga FROM menu WHERE id_menu = ?',
      [id_menu]
    );

    if (menuRows.length === 0) {
      throw new AppError(404, 'Menu tidak ditemukan');
    }

    const hargaSatuan = Number(menuRows[0].harga);
    const rawUser = (req as any).user;
    const parsedUserId = Number(rawUser?.id ?? rawUser?.id_user ?? rawUser?.userId);
    const userId = Number.isInteger(parsedUserId) && parsedUserId > 0 ? parsedUserId : null;

    const [insertRes] = await pool.query<ResultSetHeader>(
      `INSERT INTO catatan_statistik (id_menu, dibuat_oleh, jumlah_terjual, harga_satuan, catatan)
       VALUES (?, ?, ?, ?, ?)`,
      [id_menu, userId, jumlah_terjual, hargaSatuan, catatan || null]
    );

    ok(
      res,
      {
        id_statistik: insertRes.insertId,
        id_menu,
        jumlah_terjual,
        harga_satuan: hargaSatuan,
        pendapatan: jumlah_terjual * hargaSatuan,
        catatan: catatan || null,
      },
      'Data statistik berhasil ditambahkan',
      201
    );
  })
);

router.get(
  '/',
  authenticate,
  authorize('pemilik'),
  asyncHandler(async (req, res) => {
    await pastikanTabelStatistikManual();

    const periode = String(req.query.periode || 'semua');

    let filterPesanan = '';
    let filterManual = '';
    if (periode === 'hari_ini') {
      filterPesanan = 'AND DATE(p.created_at) = CURDATE()';
      filterManual = 'WHERE DATE(cs.created_at) = CURDATE()';
    } else if (periode === 'bulan_ini') {
      filterPesanan =
        'AND YEAR(p.created_at) = YEAR(CURDATE()) AND MONTH(p.created_at) = MONTH(CURDATE())';
      filterManual =
        'WHERE YEAR(cs.created_at) = YEAR(CURDATE()) AND MONTH(cs.created_at) = MONTH(CURDATE())';
    }

    const [ringkasanPesananRows] = await pool.query<RowDataPacket[]>(`
      SELECT
        COUNT(DISTINCT p.id_pesanan) AS total_transaksi,
        COALESCE(SUM(dp.jumlah), 0) AS total_item_terjual,
        COALESCE(SUM(dp.jumlah * dp.harga_satuan), 0) AS total_omzet
      FROM pesanan p
      JOIN detail_pesanan dp ON dp.id_pesanan = p.id_pesanan
      WHERE p.status = 'selesai' ${filterPesanan}
    `);

    const [ringkasanManualRows] = await pool.query<RowDataPacket[]>(`
      SELECT
        COUNT(*) AS total_input_manual,
        COALESCE(SUM(cs.jumlah_terjual), 0) AS total_item_manual,
        COALESCE(SUM(cs.jumlah_terjual * cs.harga_satuan), 0) AS total_omzet_manual
      FROM catatan_statistik cs
      ${filterManual}
    `);

    const [menuRows] = await pool.query<RowDataPacket[]>(`
      SELECT
        m.id_menu,
        m.nama_menu,
        COALESCE(SUM(gabungan.jumlah_terjual), 0) AS jumlah_terjual,
        COALESCE(SUM(gabungan.pendapatan), 0) AS pendapatan
      FROM (
        SELECT
          dp.id_menu,
          dp.jumlah AS jumlah_terjual,
          (dp.jumlah * dp.harga_satuan) AS pendapatan
        FROM detail_pesanan dp
        JOIN pesanan p ON p.id_pesanan = dp.id_pesanan
        WHERE p.status = 'selesai' ${filterPesanan}

        UNION ALL

        SELECT
          cs.id_menu,
          cs.jumlah_terjual AS jumlah_terjual,
          (cs.jumlah_terjual * cs.harga_satuan) AS pendapatan
        FROM catatan_statistik cs
        ${filterManual}
      ) gabungan
      JOIN menu m ON m.id_menu = gabungan.id_menu
      GROUP BY m.id_menu, m.nama_menu
      ORDER BY jumlah_terjual DESC, pendapatan DESC
    `);

    const rPesanan = ringkasanPesananRows[0] || {};
    const rManual = ringkasanManualRows[0] || {};

    const totalTransaksi =
      Number(rPesanan.total_transaksi || 0) +
      Number(rManual.total_input_manual || 0);
    const totalItemTerjual =
      Number(rPesanan.total_item_terjual || 0) +
      Number(rManual.total_item_manual || 0);
    const totalOmzet =
      Number(rPesanan.total_omzet || 0) +
      Number(rManual.total_omzet_manual || 0);
    const totalProfit = totalOmzet;

    ok(res, {
      periode,
      total_transaksi: totalTransaksi,
      total_item_terjual: totalItemTerjual,
      total_omzet: totalOmzet,
      total_profit: totalProfit,
      rincian_menu: menuRows.map((row) => ({
        id_menu: row.id_menu,
        nama_menu: row.nama_menu,
        jumlah_terjual: Number(row.jumlah_terjual),
        pendapatan: Number(row.pendapatan),
      })),
    });
  })
);

export default router;
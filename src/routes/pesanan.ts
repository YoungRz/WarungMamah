import { Router } from 'express';
import { z } from 'zod';
import { RowDataPacket, ResultSetHeader } from 'mysql2/promise';
import { pool } from '../db';
import { authenticate, authorize } from '../middleware/auth';
import { validate } from '../middleware/validate';
import { AppError, asyncHandler, ok, tglWIB } from '../utils';

const router = Router();

const checkoutSchema = z.object({
  tipe_pesanan: z.enum(['makan_di_tempat', 'bungkus', 'antar']),
  nomor_meja: z.string().trim().max(10).optional(),
  alamat_antar: z.string().trim().min(5).max(255).optional(),
  items: z.array(z.object({
    id_menu: z.coerce.number().int().positive(),
    jumlah: z.coerce.number().int().min(1).max(50),
    catatan: z.string().trim().max(255).optional(),
  })).min(1, 'Minimal pesan 1 menu'),
}).superRefine((d, ctx) => {
  if (d.tipe_pesanan === 'makan_di_tempat' && !d.nomor_meja) {
    ctx.addIssue({ code: 'custom', path: ['nomor_meja'], message: 'Nomor meja wajib diisi' });
  }
  if (d.tipe_pesanan === 'antar' && !d.alamat_antar) {
    ctx.addIssue({ code: 'custom', path: ['alamat_antar'], message: 'Alamat antar wajib diisi' });
  }
});

const statusSchema = z.object({
  status: z.enum(['dimasak', 'siap', 'diantar', 'selesai', 'dibatalkan']),
  alasan_batal: z.string().trim().min(3).max(255).optional(),
}).refine((d) => d.status !== 'dibatalkan' || !!d.alasan_batal, {
  message: 'Alasan pembatalan wajib diisi',
  path: ['alasan_batal'],
});

// status berikutnya yang boleh, tergantung status sekarang dan tipe pesanan
const statusBerikut = (tipe: string, status: string): string[] => {
  switch (status) {
    case 'pending': return ['dimasak', 'dibatalkan'];
    case 'dimasak': return ['siap', 'dibatalkan'];
    case 'siap': return [tipe === 'antar' ? 'diantar' : 'selesai'];
    case 'diantar': return ['selesai'];
    default: return [];
  }
};

const SELECT_PESANAN = `
  SELECT p.*, pb.nama AS nama_pembeli, kr.nama AS nama_pemroses
  FROM pesanan p
  JOIN users pb ON pb.id = p.id_pembeli
  LEFT JOIN users kr ON kr.id = p.diproses_oleh`;

// CHECKOUT (pembeli)
router.post('/', authenticate, authorize('pembeli'), validate(checkoutSchema), asyncHandler(async (req, res) => {
  const d = req.body as z.infer<typeof checkoutSchema>;

  const conn = await pool.getConnection();
  try {
    await conn.beginTransaction();

    const ids = [...new Set(d.items.map((i) => i.id_menu))];
    const [menu] = await conn.query<RowDataPacket[]>(
      'SELECT id_menu, nama_menu, harga, is_tersedia FROM menu WHERE id_menu IN (?)', [ids]
    );
    const peta = new Map(menu.map((m) => [m.id_menu as number, m]));

    let total = 0;
    for (const it of d.items) {
      const m = peta.get(it.id_menu);
      if (!m) throw new AppError(404, `Menu dengan id ${it.id_menu} tidak ditemukan`);
      if (!m.is_tersedia) throw new AppError(409, `${m.nama_menu} sedang habis`);
      total += Number(m.harga) * it.jumlah;
    }

    const [p] = await conn.query<ResultSetHeader>(
      `INSERT INTO pesanan (id_pembeli, tipe_pesanan, nomor_meja, alamat_antar, total_harga)
       VALUES (?,?,?,?,?)`,
      [
        req.user!.id,
        d.tipe_pesanan,
        d.tipe_pesanan === 'makan_di_tempat' ? d.nomor_meja : null,
        d.tipe_pesanan === 'antar' ? d.alamat_antar : null,
        Math.round(total * 100) / 100,
      ]
    );

    for (const it of d.items) {
      await conn.query(
        'INSERT INTO detail_pesanan (id_pesanan, id_menu, jumlah, harga_satuan, catatan) VALUES (?,?,?,?,?)',
        [p.insertId, it.id_menu, it.jumlah, peta.get(it.id_menu)!.harga, it.catatan ?? null]
      );
    }

    await conn.commit();
    ok(res, { id_pesanan: p.insertId, total_harga: Math.round(total * 100) / 100 }, 'Pesanan berhasil dibuat', 201);
  } catch (err) {
    await conn.rollback();
    throw err;
  } finally {
    conn.release();
  }
}));

// LIST: pembeli cuma miliknya, pemilik dan karyawan semua. Filter: ?status=&tanggal=YYYY-MM-DD
router.get('/', authenticate, asyncHandler(async (req, res) => {
  const { id, role } = req.user!;
  const where: string[] = [];
  const params: unknown[] = [];

  if (role === 'pembeli') { where.push('p.id_pembeli = ?'); params.push(id); }
  if (req.query.status) { where.push('p.status = ?'); params.push(String(req.query.status)); }
  if (req.query.tanggal) {
    const t = String(req.query.tanggal);
    if (!/^\d{4}-\d{2}-\d{2}$/.test(t)) throw new AppError(400, 'Format tanggal harus YYYY-MM-DD');
    where.push(`${tglWIB('p.created_at')} = ?`);
    params.push(t);
  }

  const [rows] = await pool.query<RowDataPacket[]>(
    `${SELECT_PESANAN} ${where.length ? 'WHERE ' + where.join(' AND ') : ''} ORDER BY p.created_at DESC`,
    params
  );
  ok(res, rows);
}));

router.get('/:id', authenticate, asyncHandler(async (req, res) => {
  const id = Number(req.params.id);
  const [rows] = await pool.query<RowDataPacket[]>(`${SELECT_PESANAN} WHERE p.id_pesanan = ?`, [id]);
  if (rows.length === 0) throw new AppError(404, 'Pesanan tidak ditemukan');

  const p = rows[0];
  if (req.user!.role === 'pembeli' && p.id_pembeli !== req.user!.id) {
    throw new AppError(403, 'Ini bukan pesanan kamu');
  }

  const [items] = await pool.query<RowDataPacket[]>(
    `SELECT d.*, m.nama_menu, m.gambar
     FROM detail_pesanan d JOIN menu m ON m.id_menu = d.id_menu
     WHERE d.id_pesanan = ?`,
    [id]
  );
  ok(res, { ...p, items });
}));

// KARYAWAN / PEMILIK ubah status
router.patch('/:id/status', authenticate, authorize('karyawan', 'pemilik'), validate(statusSchema), asyncHandler(async (req, res) => {
  const id = Number(req.params.id);
  const { status: statusBaru, alasan_batal } = req.body;

  const [rows] = await pool.query<RowDataPacket[]>(
    'SELECT status, tipe_pesanan FROM pesanan WHERE id_pesanan = ?', [id]
  );
  if (rows.length === 0) throw new AppError(404, 'Pesanan tidak ditemukan');

  const { status: statusLama, tipe_pesanan } = rows[0];
  if (!statusBerikut(tipe_pesanan, statusLama).includes(statusBaru)) {
    throw new AppError(400, `Status tidak bisa diubah dari ${statusLama} ke ${statusBaru}`);
  }

  // WHERE status = statusLama: kalo dua orang klik bareng, cuma satu yang lolos
  const [r] = await pool.query<ResultSetHeader>(
    `UPDATE pesanan SET status = ?, diproses_oleh = ?, alasan_batal = ?
     WHERE id_pesanan = ? AND status = ?`,
    [statusBaru, req.user!.id, alasan_batal ?? null, id, statusLama]
  );
  if (r.affectedRows === 0) throw new AppError(409, 'Status pesanan baru saja berubah, muat ulang dulu');

  ok(res, null, `Status pesanan menjadi ${statusBaru}`);
}));

// PEMBELI batalin, cuma pas pending
router.patch('/:id/batal', authenticate, authorize('pembeli'), asyncHandler(async (req, res) => {
  const [r] = await pool.query<ResultSetHeader>(
    `UPDATE pesanan SET status = 'dibatalkan', alasan_batal = 'Dibatalkan pembeli'
     WHERE id_pesanan = ? AND id_pembeli = ? AND status = 'pending'`,
    [Number(req.params.id), req.user!.id]
  );
  if (r.affectedRows === 0) {
    throw new AppError(400, 'Pesanan tidak ditemukan atau sudah tidak bisa dibatalkan');
  }
  ok(res, null, 'Pesanan dibatalkan');
}));

export default router;

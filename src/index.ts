import express from 'express';
import cors from 'cors';
import { config } from './config';
import { UPLOAD_DIR } from './middleware/upload';
import { errorHandler } from './middleware/error';
import { AppError, ok } from './utils';
import authRoutes from './routes/auth';
import kategoriRoutes from './routes/kategori';
import menuRoutes from './routes/menu';
import pesananRoutes from './routes/pesanan';
import usersRoutes from './routes/users';
import laporanRoutes from './routes/laporan';
import statistikRoutes from './routes/statistik';

const app = express();

app.use(cors());
app.use(express.json());
app.use(express.urlencoded({ extended: true }));
app.use(
  '/uploads',
  express.static(UPLOAD_DIR, {
    maxAge: '1h',
    fallthrough: true,
  })
);

app.get('/', (_req, res) => {
  ok(res, null, 'API jalan');
});

app.use('/auth', authRoutes);
app.use('/kategori', kategoriRoutes);
app.use('/menu', menuRoutes);
app.use('/pesanan', pesananRoutes);
app.use('/users', usersRoutes);
app.use('/laporan/statistik', statistikRoutes);
app.use('/laporan', laporanRoutes);

app.use((_req, _res, next) => next(new AppError(404, 'Endpoint tidak ditemukan')));
app.use(errorHandler);

if (!process.env.VERCEL) {
  app.listen(config.port, () => {
    console.log(`Server jalan di port ${config.port}`);
  });
}

export default app;
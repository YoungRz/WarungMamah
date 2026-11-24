import 'dotenv/config';

const wajib = (key: string): string => {
  const v = process.env[key];
  if (!v) throw new Error(`Env ${key} belum diisi di .env`);
  return v;
};

export const config = {
  port: Number(process.env.PORT) || 3000,
  jwtSecret: wajib('JWT_SECRET'),
  db: {
    host: wajib('DB_HOST'),
    port: Number(wajib('DB_PORT')),
    user: wajib('DB_USER'),
    password: wajib('DB_PASSWORD'),
    database: wajib('DB_NAME'),
    caPath: process.env.DB_CA_PATH ?? './ca.pem',
  },
};

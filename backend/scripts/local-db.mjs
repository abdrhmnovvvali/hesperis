// Runs a real PostgreSQL locally without Docker (binaries come from the
// `embedded-postgres` npm package). Data lives in ./.pgdata.
//   npm run db:local          → start on port 5433 and keep running
import { existsSync } from 'node:fs';
import EmbeddedPostgres from 'embedded-postgres';

const port = Number(process.env.LOCAL_DB_PORT ?? 5433);
const databaseDir = process.env.LOCAL_DB_DIR ?? './.pgdata';
const fresh = !existsSync(databaseDir);

const pg = new EmbeddedPostgres({
  databaseDir,
  user: 'hesperis',
  password: 'hesperis',
  port,
  persistent: true,
});

if (fresh) await pg.initialise();
await pg.start();
if (fresh) await pg.createDatabase('hesperis');

console.log(`Postgres ready: postgresql://hesperis:hesperis@localhost:${port}/hesperis`);

const stop = async () => {
  await pg.stop();
  process.exit(0);
};
process.on('SIGINT', stop);
process.on('SIGTERM', stop);
setInterval(() => {}, 1 << 30);

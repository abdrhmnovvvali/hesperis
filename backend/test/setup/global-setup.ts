import { execSync } from 'node:child_process';
import { rmSync } from 'node:fs';
import { createServer } from 'node:net';
import EmbeddedPostgres from 'embedded-postgres';
import type { TestProject } from 'vitest/node';

declare module 'vitest' {
  export interface ProvidedContext {
    databaseUrl: string;
  }
}

const freePort = () =>
  new Promise<number>((resolve) => {
    const srv = createServer();
    srv.listen(0, () => {
      const { port } = srv.address() as { port: number };
      srv.close(() => resolve(port));
    });
  });

/** Real PostgreSQL for e2e tests (no Docker needed), wiped every run. */
export default async function setup(project: TestProject) {
  const dir = './.pgdata-test';
  rmSync(dir, { recursive: true, force: true });
  const port = await freePort();
  const pg = new EmbeddedPostgres({
    databaseDir: dir,
    user: 'test',
    password: 'test',
    port,
    persistent: false,
  });
  await pg.initialise();
  await pg.start();
  await pg.createDatabase('hesperis_test');

  const databaseUrl = `postgresql://test:test@localhost:${port}/hesperis_test`;
  execSync('npx prisma migrate deploy', {
    env: { ...process.env, DATABASE_URL: databaseUrl },
    stdio: 'ignore',
  });
  project.provide('databaseUrl', databaseUrl);

  return async () => {
    await pg.stop();
    rmSync(dir, { recursive: true, force: true });
  };
}

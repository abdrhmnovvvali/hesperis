// pm2 process for the production API (see scripts/deploy.sh).
// Secrets live in .env next to this file on the server, never in git.
module.exports = {
  apps: [
    {
      name: 'hesperis-api',
      cwd: __dirname,
      script: 'dist/main.js',
      // Node 24 installed for this app only; the server's own Node stays.
      interpreter: process.env.HESPERIS_NODE ?? '/opt/node-24/bin/node',
      node_args: '--env-file=.env',
      max_memory_restart: '600M',
    },
  ],
};

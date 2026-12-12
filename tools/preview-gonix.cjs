'use strict';

const { createServer } = require('node:http');
const { readFileSync, realpathSync } = require('node:fs');
const { extname, resolve, sep } = require('node:path');

const root = realpathSync(resolve(__dirname, '..', 'docs'));
const launcher = resolve(__dirname, '..', 'Lanzador.ps1');
const prefix = '/gonix/';
const host = '127.0.0.1';
const port = Number(process.argv[2] ?? 4173);
const types = new Map([
  ['.html', 'text/html; charset=utf-8'],
  ['.css', 'text/css; charset=utf-8'],
  ['.js', 'text/javascript; charset=utf-8'],
  ['.jpg', 'image/jpeg'],
  ['.png', 'image/png'],
  ['.svg', 'image/svg+xml'],
  ['.webp', 'image/webp'],
  ['.xml', 'application/xml; charset=utf-8'],
  ['.txt', 'text/plain; charset=utf-8']
]);

if (!Number.isInteger(port) || port < 0 || port > 65535) {
  console.error('Elegí un puerto entre 0 y 65535.');
  process.exitCode = 1;
} else {
  const server = createServer((request, response) => {
    response.setHeader('Cache-Control', 'no-store');
    response.setHeader('X-Content-Type-Options', 'nosniff');
    if (request.method !== 'GET' && request.method !== 'HEAD') {
      response.writeHead(405, { Allow: 'GET, HEAD' }).end();
      return;
    }

    try {
      const path = new URL(request.url, 'http://' + host).pathname;
      if (path === '/' || path === '/gonix') {
        response.writeHead(302, { Location: prefix }).end();
        return;
      }
      if (!path.startsWith(prefix)) throw new Error('Outside site');
      const relative = decodeURIComponent(path.slice(prefix.length));
      const name = relative + (path.endsWith('/') ? 'index.html' : '');
      const type = types.get(extname(name));
      if (!type) throw new Error('Unsupported file');

      let body;
      if (relative === 'win.txt') {
        // Match the Pages artifact without writing a generated file.
        body = readFileSync(launcher, 'utf8').replace(/^\uFEFF/, '');
      } else {
        const file = realpathSync(resolve(root, name));
        if (!file.startsWith(root + sep)) throw new Error('Outside site');
        body = readFileSync(file);
      }
      response.writeHead(200, { 'Content-Type': type, 'Content-Length': Buffer.byteLength(body) });
      response.end(request.method === 'HEAD' ? undefined : body);
    } catch {
      response.writeHead(404, { 'Content-Type': 'text/plain; charset=utf-8' }).end('Página no encontrada.');
    }
  });
  server.on('error', (error) => {
    console.error(error.code === 'EADDRINUSE' ? 'Ese puerto está ocupado. Probá con el puerto 0.' : error.message);
    process.exitCode = 1;
  });
  server.listen(port, host, () => console.log('Vista previa de Gonix en http://' + host + ':' + server.address().port + prefix));
}

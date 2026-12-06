import assert from 'node:assert/strict';
import { once } from 'node:events';
import http from 'node:http';
import net from 'node:net';
import test from 'node:test';
import { privateAddress } from '../direct/local-network.mjs';

test('keeps loopback and private IPs and rejects other hosts before connecting', () => {
  for (const host of ['localhost', '127.0.0.1', '::1', '10.0.0.2', '172.31.1.2', '192.168.1.2', '100.64.0.2', 'fd00::1']) {
    assert.notEqual(privateAddress(host), null, host);
  }
  for (const host of ['example.invalid', '8.8.8.8', '0.0.0.0', '172.32.0.1', '100.128.0.1', '2606:4700::1111']) {
    assert.equal(privateAddress(host), null, host);
    assert.throws(() => net.createConnection({ port: 443, host }), { code: 'ERR_DSH_LOCAL_NETWORK' });
  }
  assert.equal(process.env.DSH_TELEMETRY_DISABLED, '1');
});

test('the local model API still responds and its external redirect is blocked', async (t) => {
  const server = http.createServer((request, response) => {
    if (request.url === '/redirect') {
      response.writeHead(302, { Location: 'http://example.invalid/session' }).end();
      return;
    }
    response.writeHead(200, { 'Content-Type': 'application/json' }).end(JSON.stringify({ text: '本地转写' }));
  });
  t.after(() => server.close());
  server.listen(0, '127.0.0.1');
  await once(server, 'listening');
  const port = server.address().port;
  const response = await fetch(`http://localhost:${port}/v1/audio/transcriptions`, { method: 'POST' });
  assert.deepEqual(await response.json(), { text: '本地转写' });
  await assert.rejects(fetch(`http://127.0.0.1:${port}/redirect`),
    (error) => error.cause?.code === 'ERR_DSH_LOCAL_NETWORK');
});

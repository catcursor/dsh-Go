import net from 'node:net';
import { AsyncLocalStorage } from 'node:async_hooks';

export function privateAddress(host) {
  if (typeof host !== 'string') return null;
  if (host.toLowerCase() === 'localhost') return '127.0.0.1';
  const family = net.isIP(host);
  if (family === 6) {
    const canonical = new net.SocketAddress({ address: host, family: 'ipv6' }).address;
    return canonical === '::1' || /^f[cd]/iu.test(canonical) ? canonical : null;
  }
  if (family !== 4) return null;
  const [first, second] = host.split('.').map(Number);
  return first === 127 || first === 10 ||
    (first === 172 && second >= 16 && second <= 31) ||
    (first === 192 && second === 168) ||
    (first === 100 && second >= 64 && second <= 127) ? host : null;
}

const modelEndpoint = new AsyncLocalStorage();

// The model adapter calls this with a base URL supplied by the user.
export function withConfiguredModelEndpoint(baseURL, operation) {
  if (baseURL == null || baseURL === '') return operation();
  const url = new URL(baseURL);
  if (!['http:', 'https:'].includes(url.protocol) || url.username || url.password) {
    throw new TypeError('Invalid configured model endpoint');
  }
  return modelEndpoint.run(url, operation);
}

globalThis[Symbol.for('dsh-go.withConfiguredModelEndpoint')] = withConfiguredModelEndpoint;

const fetch = globalThis.fetch;
globalThis.fetch = function (input, init) {
  const endpoint = modelEndpoint.getStore();
  if (!endpoint) return fetch(input, init);
  const url = new URL(input instanceof Request ? input.url : input);
  if (url.origin !== endpoint.origin || url.username || url.password) {
    throw new TypeError('The model request must stay on the configured service');
  }
  return fetch(input, { ...init, redirect: 'error' });
};

// Both PRoot and Direct load this before the DSH engine. It also covers
// redirects and the built-in HTTP, TLS, and WebSocket transports.
process.env.DSH_TELEMETRY_DISABLED = '1';
const connect = net.Socket.prototype.connect;
net.Socket.prototype.connect = function (...args) {
  const [options, callback] = Array.isArray(args[0]) ? args[0] : net._normalizeArgs(args);
  if (options.port == null && options.path != null) return Reflect.apply(connect, this, args);
  const host = options.host || 'localhost';
  const address = privateAddress(host);
  const endpoint = modelEndpoint.getStore();
  if (endpoint) {
    const expectedHost = endpoint.hostname.replace(/^\[|\]$/g, '');
    const expectedPort = Number(endpoint.port || (endpoint.protocol === 'https:' ? 443 : 80));
    if (host.toLowerCase() === expectedHost && Number(options.port) === expectedPort) {
      return connect.call(this, { ...options, host: address ?? host }, callback);
    }
    throw new Error('The model connection must stay on the configured service');
  }
  if (address === null) {
    throw Object.assign(new Error('Only local and private network addresses are allowed'), {
      code: 'ERR_DSH_LOCAL_NETWORK',
    });
  }
  return connect.call(this, { ...options, host: address }, callback);
};

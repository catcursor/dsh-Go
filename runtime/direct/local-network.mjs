import net from 'node:net';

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

// Both PRoot and Direct load this before the DSH engine. It also covers
// redirects and the built-in HTTP, TLS, and WebSocket transports.
process.env.DSH_TELEMETRY_DISABLED = '1';
const connect = net.Socket.prototype.connect;
net.Socket.prototype.connect = function (...args) {
  const [options, callback] = Array.isArray(args[0]) ? args[0] : net._normalizeArgs(args);
  if (options.port == null && options.path != null) return Reflect.apply(connect, this, args);
  const address = privateAddress(options.host || 'localhost');
  if (address === null) {
    throw Object.assign(new Error('Only local and private network addresses are allowed'), {
      code: 'ERR_DSH_LOCAL_NETWORK',
    });
  }
  return connect.call(this, { ...options, host: address }, callback);
};

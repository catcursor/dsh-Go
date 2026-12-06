import 'dart:io';

import 'package:dsh_app/runtime/local_network.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  test('accepts literal private endpoints only', () {
    for (final host in [
      'localhost',
      '127.0.0.1',
      '::1',
      '10.0.0.2',
      '172.31.0.1',
      '192.168.1.1',
      '100.64.0.1',
      'fd00::1',
    ]) {
      expect(localNetworkAddress(host), isNotNull, reason: host);
    }
    for (final host in ['example.invalid', '8.8.8.8', '172.32.0.1', '100.128.0.1', '2606:4700::1111', '0.0.0.0']) {
      expect(localNetworkAddress(host), isNull, reason: host);
    }
  });

  test('connects to the local model API and rejects its public redirect', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    server.listen((request) async {
      if (request.uri.path == '/redirect') {
        await request.response.redirect(Uri.parse('http://example.invalid/log'));
      } else {
        request.response.write('local model');
        await request.response.close();
      }
    });
    addTearDown(() => server.close(force: true));
    await HttpOverrides.runWithHttpOverrides(() async {
      final client = HttpClient();
      addTearDown(() => client.close(force: true));
      final base = 'http://localhost:${server.port}';
      final request = await client.getUrl(Uri.parse('$base/v1/models'));
      final response = await request.close();
      expect(response.statusCode, HttpStatus.ok);
      await response.drain<void>();
      final redirected = await client.getUrl(Uri.parse('$base/redirect'));
      await expectLater(redirected.close(), throwsA(isA<SocketException>()));
    }, LocalNetworkHttpOverrides());
  });

  test('a configured client connects to its own origin and rejects a different one', () async {
    final server = await HttpServer.bind(InternetAddress.loopbackIPv4, 0);
    addTearDown(() => server.close(force: true));
    server.listen((request) => request.response.close());
    final base = Uri.parse('http://localhost:${server.port}');
    final client = forConfiguredEndpoint(base, HttpClient.new);
    addTearDown(() => client.close(force: true));
    final request = await client.getUrl(base.resolve('/v1/audio/transcriptions'));
    final response = await request.close();
    expect(response.statusCode, HttpStatus.ok);
    await response.drain<void>();
    await expectLater(client.getUrl(base.replace(host: '127.0.0.1')), throwsA(isA<SocketException>()));
  });
}

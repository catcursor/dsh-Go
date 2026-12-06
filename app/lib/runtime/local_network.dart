import 'dart:io';

/// Use literal private addresses so a hostname cannot resolve outside the LAN.
InternetAddress? localNetworkAddress(String host) {
  if (host.toLowerCase() == 'localhost') return InternetAddress.loopbackIPv4;
  final literal = host.startsWith('[') && host.endsWith(']') ? host.substring(1, host.length - 1) : host;
  final address = InternetAddress.tryParse(literal);
  if (address == null) return null;
  if (address.isLoopback) return address;
  final bytes = address.rawAddress;
  if (address.type == InternetAddressType.IPv6) {
    return (bytes.first & 0xfe) == 0xfc ? address : null;
  }
  final first = bytes[0];
  final second = bytes[1];
  return first == 10 ||
          (first == 172 && second >= 16 && second <= 31) ||
          (first == 192 && second == 168) ||
          (first == 100 && second >= 64 && second <= 127)
      ? address
      : null;
}

class LocalNetworkHttpOverrides extends HttpOverrides {
  LocalNetworkHttpOverrides({this.configuredEndpoint});

  final Uri? configuredEndpoint;

  @override
  HttpClient createHttpClient(SecurityContext? context) {
    final client = super.createHttpClient(context);
    client.findProxy = (_) => 'DIRECT';
    client.connectionFactory = (uri, proxyHost, proxyPort) {
      final endpoint = configuredEndpoint;
      if (endpoint != null) {
        if (uri.origin != endpoint.origin || proxyHost != null || proxyPort != null) {
          return Future.error(const SocketException('The request must stay on the configured service'));
        }
        return Socket.startConnect(localNetworkAddress(uri.host) ?? uri.host, uri.port);
      }
      final address = localNetworkAddress(uri.host);
      if (address == null || proxyHost != null || proxyPort != null) {
        return Future.error(const SocketException('Only local and private network addresses are allowed'));
      }
      return Socket.startConnect(address, uri.port);
    };
    return client;
  }
}

/// Give a dedicated client access to the service selected in settings.
T forConfiguredEndpoint<T>(Uri endpoint, T Function() createClient) =>
    HttpOverrides.runWithHttpOverrides(createClient, LocalNetworkHttpOverrides(configuredEndpoint: endpoint));

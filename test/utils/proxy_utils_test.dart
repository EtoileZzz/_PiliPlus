import 'package:PiliPlus/utils/proxy_utils.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  group('ProxyUtils.resolveHttpProxy', () {
    test('normalizes manual bare host and port', () {
      expect(
        ProxyUtils.resolveHttpProxy(
          enableManualProxy: true,
          manualHost: ' 127.0.0.1 ',
          manualPort: ' 7890 ',
        ),
        'http://127.0.0.1:7890',
      );
    });

    test('preserves valid scheme and parses host:port format', () {
      expect(
        ProxyUtils.resolveHttpProxy(
          enableManualProxy: true,
          manualHost: 'https://proxy.example.com/',
          manualPort: '8443',
        ),
        'https://proxy.example.com:8443',
      );
      expect(
        ProxyUtils.resolveHttpProxy(
          enableManualProxy: true,
          manualHost: 'socks5://127.0.0.1:1080',
          manualPort: '',
        ),
        'socks5://127.0.0.1:1080',
      );
    });

    test('wraps bare IPv6 literal and keeps bracketed IPv6', () {
      expect(
        ProxyUtils.resolveHttpProxy(
          enableManualProxy: true,
          manualHost: '::1',
          manualPort: '7890',
        ),
        'http://[::1]:7890',
      );
      expect(
        ProxyUtils.resolveHttpProxy(
          enableManualProxy: true,
          manualHost: '[::1]:7890',
          manualPort: '',
        ),
        'http://[::1]:7890',
      );
    });

    test('rejects invalid or missing ports', () {
      expect(
        ProxyUtils.resolveHttpProxy(
          enableManualProxy: true,
          manualHost: '127.0.0.1',
          manualPort: '0',
        ),
        isNull,
      );
      expect(
        ProxyUtils.resolveHttpProxy(
          enableManualProxy: true,
          manualHost: '127.0.0.1',
          manualPort: '70000',
        ),
        isNull,
      );
      expect(
        ProxyUtils.resolveHttpProxy(
          enableManualProxy: true,
          manualHost: '127.0.0.1',
          manualPort: '',
        ),
        isNull,
      );
    });

    test('resolves environment variables when manual proxy disabled', () {
      final env = <String, String>{
        'HTTP_PROXY': '127.0.0.1:7890',
        'HTTPS_PROXY': 'http://127.0.0.1:7891',
      };
      expect(
        ProxyUtils.resolveHttpProxy(
          enableManualProxy: false,
          environment: env,
          targetUri: Uri.parse('https://upos-sz-mirrorali.bilivideo.com/a.m4s'),
        ),
        'http://127.0.0.1:7891',
      );
      expect(
        ProxyUtils.resolveHttpProxy(
          enableManualProxy: false,
          environment: env,
          targetUri: Uri.parse('http://api.bilibili.com/x'),
        ),
        'http://127.0.0.1:7890',
      );
      expect(
        ProxyUtils.resolveHttpProxy(
          enableManualProxy: false,
          environment: {'all_proxy': 'socks5h://127.0.0.1:1080'},
        ),
        'socks5h://127.0.0.1:1080',
      );
    });

    test('honors NO_PROXY bypass rules', () {
      final env = <String, String>{
        'HTTPS_PROXY': 'http://127.0.0.1:7890',
        'NO_PROXY': 'localhost, .bilivideo.com, 192.168.1.1:8080',
      };
      expect(
        ProxyUtils.resolveHttpProxy(
          enableManualProxy: false,
          environment: env,
          targetUri: Uri.parse('https://upos-sz-mirrorali.bilivideo.com/a.m4s'),
        ),
        isNull,
      );
      expect(
        ProxyUtils.resolveHttpProxy(
          enableManualProxy: false,
          environment: env,
          targetUri: Uri.parse('https://api.bilibili.com/x'),
        ),
        'http://127.0.0.1:7890',
      );
    });
  });

  group('ProxyUtils.formatDartProxyDirective', () {
    test('returns PROXY host:port for HTTP/HTTPS and DIRECT for non-HTTP', () {
      expect(
        ProxyUtils.formatDartProxyDirective(
          enableManualProxy: true,
          manualHost: '127.0.0.1',
          manualPort: '7890',
        ),
        'PROXY 127.0.0.1:7890',
      );
      expect(
        ProxyUtils.formatDartProxyDirective(
          enableManualProxy: true,
          manualHost: 'socks5://127.0.0.1:1080',
          manualPort: '',
        ),
        'DIRECT',
      );
      expect(
        ProxyUtils.formatDartProxyDirective(
          enableManualProxy: false,
          environment: const {},
        ),
        'DIRECT',
      );
    });
  });

  group('ProxyUtils.buildMpvNetworkOptions', () {
    test(
      'omits http-proxy initially unless includeEmptyProxy and never forces tls-verify yes',
      () {
        final initialOpts = ProxyUtils.buildMpvNetworkOptions(
          proxyUrl: null,
          badCertificateCallback: false,
        );
        expect(initialOpts.containsKey('http-proxy'), isFalse);
        expect(initialOpts['network-timeout'], '15');
        expect(
          initialOpts['stream-lavf-o'],
          contains('reconnect=1,reconnect_streamed=1,reconnect_on_network_error=1'),
        );
        expect(initialOpts['stream-lavf-o'], isNot(contains('4xx,5xx')));
        expect(initialOpts.containsKey('tls-verify'), isFalse);

        final clearOpts = ProxyUtils.buildMpvNetworkOptions(
          proxyUrl: null,
          badCertificateCallback: false,
          includeEmptyProxy: true,
        );
        expect(clearOpts['http-proxy'], '');
      },
    );

    test('sets http-proxy and disables tls-verify when proxy active', () {
      final opts = ProxyUtils.buildMpvNetworkOptions(
        proxyUrl: '127.0.0.1:7890',
        badCertificateCallback: false,
      );
      expect(opts['http-proxy'], 'http://127.0.0.1:7890');
      expect(opts['network-timeout'], '15');
      expect(opts['tls-verify'], 'no');
    });
  });
}

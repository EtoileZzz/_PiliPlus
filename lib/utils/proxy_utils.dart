import 'dart:io' show Platform;

import 'package:PiliPlus/utils/storage_pref.dart';
import 'package:flutter/foundation.dart' show visibleForTesting;
import 'package:media_kit/media_kit.dart';

abstract final class ProxyUtils {
  static const String _unsetProxy = '__PILI_UNSET_PROXY__';
  static const Set<String> _supportedSchemes = {
    'http',
    'https',
    'socks4',
    'socks4a',
    'socks5',
    'socks5h',
  };

  static String? resolveHttpProxy({
    bool? enableManualProxy,
    String? manualHost,
    String? manualPort,
    Map<String, String>? environment,
    Uri? targetUri,
  }) {
    final useManual = enableManualProxy ?? Pref.enableSystemProxy;
    if (useManual) {
      final host = manualHost ?? Pref.systemProxyHost;
      final port = manualPort ?? Pref.systemProxyPort;
      return normalizeProxyUrl(host, port);
    }

    final env = environment ?? Platform.environment;
    if (env.isEmpty) {
      return null;
    }

    if (targetUri != null && _isBypassedByNoProxy(targetUri, env)) {
      return null;
    }

    final keys = targetUri?.scheme == 'http'
        ? const [
            'HTTP_PROXY',
            'http_proxy',
            'HTTPS_PROXY',
            'https_proxy',
            'ALL_PROXY',
            'all_proxy',
          ]
        : const [
            'HTTPS_PROXY',
            'https_proxy',
            'HTTP_PROXY',
            'http_proxy',
            'ALL_PROXY',
            'all_proxy',
          ];

    for (final key in keys) {
      final value = env[key];
      if (value != null && value.trim().isNotEmpty) {
        final normalized = normalizeProxyUrl(value);
        if (normalized != null) {
          return normalized;
        }
      }
    }
    return null;
  }

  static Uri? resolveHttpProxyUri({
    bool? enableManualProxy,
    String? manualHost,
    String? manualPort,
    Map<String, String>? environment,
    Uri? targetUri,
  }) {
    final proxy = resolveHttpProxy(
      enableManualProxy: enableManualProxy,
      manualHost: manualHost,
      manualPort: manualPort,
      environment: environment,
      targetUri: targetUri,
    );
    if (proxy == null) {
      return null;
    }
    final uri = Uri.tryParse(proxy);
    if (uri == null || (uri.scheme != 'http' && uri.scheme != 'https')) {
      return null;
    }
    return uri;
  }

  static String formatDartProxyDirective({
    Uri? targetUri,
    bool? enableManualProxy,
    String? manualHost,
    String? manualPort,
    Map<String, String>? environment,
  }) {
    final uri = resolveHttpProxyUri(
      enableManualProxy: enableManualProxy,
      manualHost: manualHost,
      manualPort: manualPort,
      environment: environment,
      targetUri: targetUri,
    );
    if (uri == null) {
      return 'DIRECT';
    }
    final host = uri.host.contains(':') ? '[${uri.host}]' : uri.host;
    return 'PROXY $host:${uri.port}';
  }

  static Map<String, String> buildMpvNetworkOptions({
    String? proxyUrl = _unsetProxy,
    bool? badCertificateCallback,
    bool includeEmptyProxy = false,
  }) {
    final String? effectiveProxy;
    if (identical(proxyUrl, _unsetProxy)) {
      effectiveProxy = resolveHttpProxy();
    } else if (proxyUrl == null || proxyUrl.trim().isEmpty) {
      effectiveProxy = null;
    } else {
      effectiveProxy = normalizeProxyUrl(proxyUrl);
    }

    final allowBadCert =
        effectiveProxy != null ||
        (badCertificateCallback ?? Pref.badCertificateCallback);

    return <String, String>{
      if (effectiveProxy != null)
        'http-proxy': effectiveProxy
      else if (includeEmptyProxy)
        'http-proxy': '',
      'network-timeout': '15',
      'stream-lavf-o':
          'reconnect=1,reconnect_streamed=1,reconnect_on_network_error=1,reconnect_delay_max=5',
      if (allowBadCert) 'tls-verify': 'no',
    };
  }

  static void applyMpvNetworkOptions(
    NativePlayer player, {
    String? proxyUrl = _unsetProxy,
    bool? badCertificateCallback,
  }) {
    if (player.disposed) {
      return;
    }
    final options = buildMpvNetworkOptions(
      proxyUrl: proxyUrl,
      badCertificateCallback: badCertificateCallback,
      includeEmptyProxy: true,
    );
    for (final entry in options.entries) {
      try {
        player.command(['set', entry.key, entry.value]).catchError((_) {});
      } catch (_) {}
    }
  }

  @visibleForTesting
  static String? normalizeProxyUrl(String rawHost, [String rawPort = '']) {
    final trimmedHost = rawHost.trim();
    final trimmedPort = rawPort.trim();
    if (trimmedHost.isEmpty) {
      return null;
    }

    String scheme = 'http';
    String rest = trimmedHost;
    final schemeSep = rest.indexOf('://');
    if (schemeSep != -1) {
      if (schemeSep == 0) {
        return null;
      }
      scheme = rest.substring(0, schemeSep).toLowerCase();
      rest = rest.substring(schemeSep + 3);
    }

    if (!_supportedSchemes.contains(scheme)) {
      return null;
    }

    final slashIdx = rest.indexOf('/');
    if (slashIdx != -1) {
      rest = rest.substring(0, slashIdx);
    }
    if (rest.isEmpty) {
      return null;
    }

    final int resolvedPort;
    final Uri? parsedUri;

    if (trimmedPort.isNotEmpty) {
      final explicitPort = int.tryParse(trimmedPort);
      if (explicitPort == null || explicitPort < 1 || explicitPort > 65535) {
        return null;
      }
      resolvedPort = explicitPort;

      // Wrap unbracketed IPv6 literals before building Uri.
      final atIdx = rest.lastIndexOf('@');
      final userInfoPrefix = atIdx == -1 ? '' : rest.substring(0, atIdx + 1);
      var hostPart = atIdx == -1 ? rest : rest.substring(atIdx + 1);
      if (!hostPart.startsWith('[') &&
          hostPart.indexOf(':') != hostPart.lastIndexOf(':')) {
        hostPart = '[$hostPart]';
      }
      final candidate = Uri.tryParse('$scheme://$userInfoPrefix$hostPart');
      if (candidate == null ||
          !candidate.hasAuthority ||
          candidate.host.isEmpty) {
        return null;
      }
      parsedUri = candidate;
    } else {
      final candidate = Uri.tryParse('$scheme://$rest');
      if (candidate == null ||
          !candidate.hasAuthority ||
          candidate.host.isEmpty ||
          !candidate.hasPort ||
          candidate.port < 1 ||
          candidate.port > 65535) {
        return null;
      }
      resolvedPort = candidate.port;
      parsedUri = candidate;
    }

    final hostOut = parsedUri.host.contains(':')
        ? '[${parsedUri.host}]'
        : parsedUri.host;
    final userInfoOut = parsedUri.userInfo.isNotEmpty
        ? '${parsedUri.userInfo}@'
        : '';
    return '$scheme://$userInfoOut$hostOut:$resolvedPort';
  }

  static bool _isBypassedByNoProxy(
    Uri targetUri,
    Map<String, String> env,
  ) {
    final noProxy = (env['NO_PROXY'] ?? env['no_proxy'] ?? '').trim();
    if (noProxy.isEmpty || targetUri.host.isEmpty) {
      return false;
    }

    final targetHost = targetUri.host.toLowerCase();
    for (final rawRule in noProxy.split(',')) {
      var rule = rawRule.trim().toLowerCase();
      if (rule.isEmpty) {
        continue;
      }
      if (rule == '*') {
        return true;
      }

      // Strip optional trailing :port on non-IPv6 rules or [ipv6]:port rules.
      if (rule.startsWith('[')) {
        final closeIdx = rule.indexOf(']');
        if (closeIdx != -1) {
          rule = rule.substring(1, closeIdx);
        }
      } else {
        final colonIdx = rule.indexOf(':');
        if (colonIdx != -1 && colonIdx == rule.lastIndexOf(':')) {
          rule = rule.substring(0, colonIdx);
        }
      }

      final cleanRule = rule.startsWith('.') ? rule.substring(1) : rule;
      if (cleanRule.isEmpty) {
        continue;
      }
      if (targetHost == cleanRule || targetHost.endsWith('.$cleanRule')) {
        return true;
      }
    }
    return false;
  }
}

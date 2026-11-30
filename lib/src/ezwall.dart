import 'dart:async';

import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';

import 'ezwall_config.dart';
import 'ezwall_error.dart';
import 'ezwall_listener.dart';
import 'ezwall_options.dart';

/// Public entry point for the Ezwall Flutter Android Offerwall SDK.
class Ezwall {
  Ezwall._();

  static const MethodChannel _channel = MethodChannel('gg.ezwall.sdk/methods');
  static final StreamController<EzwallEvent> _eventsController =
      StreamController<EzwallEvent>.broadcast();

  static EzwallConfig _config = const EzwallConfig();
  static EzwallListener? _activeListener;
  static bool _handlerRegistered = false;

  /// Broadcast stream of [EzwallOpenedEvent], [EzwallClosedEvent], and [EzwallErrorEvent].
  static Stream<EzwallEvent> get events => _eventsController.stream;

  /// Current SDK configuration.
  static EzwallConfig get config => _config;

  static bool get _isSupportedAndroid =>
      !kIsWeb && defaultTargetPlatform == TargetPlatform.android;

  static void _ensureMethodCallHandler() {
    if (_handlerRegistered) {
      return;
    }
    _handlerRegistered = true;
    _channel.setMethodCallHandler(_handleNativeCall);
  }

  static Future<void> _handleNativeCall(MethodCall call) async {
    switch (call.method) {
      case 'onOpened':
        _activeListener?.onOpened?.call();
        _eventsController.add(const EzwallOpenedEvent());
      case 'onClosed':
        final EzwallListener? listener = _activeListener;
        _activeListener = null;
        listener?.onClosed?.call();
        _eventsController.add(const EzwallClosedEvent());
      case 'onError':
        final Map<Object?, Object?> args =
            (call.arguments as Map<Object?, Object?>?) ??
                const <Object?, Object?>{};
        final EzwallError error = EzwallError(
          code: EzwallErrorCode.fromNativeCode(args['code'] as String?),
          message: (args['message'] as String?) ?? 'Unknown Ezwall SDK error.',
        );
        _activeListener?.onError?.call(error);
        _eventsController.add(EzwallErrorEvent(error));
    }
  }

  /// Configure the Ezwall host origin and optional GAID collection.
  static Future<void> configure(EzwallConfig config) async {
    final String? normalized = normalizeBaseUrl(config.baseUrl);
    if (normalized == null) {
      throw ArgumentError.value(
        config.baseUrl,
        'config.baseUrl',
        'Ezwall baseUrl must be a valid HTTPS origin without path or query.',
      );
    }

    _ensureMethodCallHandler();
    final EzwallConfig effective = EzwallConfig(
      baseUrl: normalized,
      collectGaid: config.collectGaid,
    );
    _config = effective;

    if (!_isSupportedAndroid) {
      return;
    }

    await _channel.invokeMethod<void>('configure', <String, Object?>{
      'baseUrl': effective.baseUrl,
      'collectGaid': effective.collectGaid,
    });
  }

  /// Quick launch: opens the hosted Ezwall offerwall without a server session call.
  /// Never embed a placement API key inside your Flutter app.
  static Future<void> showOfferwall({
    required String placementId,
    required String externalUserId,
    EzwallOptions options = const EzwallOptions(),
    EzwallListener? listener,
  }) async {
    _ensureMethodCallHandler();

    if (!_isSupportedAndroid) {
      _emitLocalError(
        listener,
        const EzwallError(
          code: EzwallErrorCode.unsupportedPlatform,
          message: 'Ezwall Android SDK is supported only on Android builds.',
        ),
      );
      return;
    }

    if (placementId.trim().isEmpty || externalUserId.trim().isEmpty) {
      _emitLocalError(
        listener,
        const EzwallError(
          code: EzwallErrorCode.invalidParameters,
          message: 'placementId and externalUserId must not be empty.',
        ),
      );
      return;
    }

    _activeListener = listener;
    try {
      await _channel.invokeMethod<void>('showOfferwall', <String, Object?>{
        'placementId': placementId,
        'externalUserId': externalUserId,
        'view': options.view.wireName,
        'subId1': options.subId1,
        'subId2': options.subId2,
        'subId3': options.subId3,
      });
    } on PlatformException catch (e) {
      _activeListener = null;
      _emitLocalError(
        listener,
        EzwallError(
          code: EzwallErrorCode.fromNativeCode(e.code),
          message: e.message ?? 'Failed to open Ezwall offerwall.',
        ),
      );
    }
  }

  /// Secure server session launch: opens a single-use URL obtained on your server
  /// via POST /api/v1/partner/sessions (omitting embed_origin for Android App placements).
  static Future<void> showOfferwallWithSessionUrl({
    required String sessionUrl,
    EzwallListener? listener,
  }) async {
    _ensureMethodCallHandler();

    if (!_isSupportedAndroid) {
      _emitLocalError(
        listener,
        const EzwallError(
          code: EzwallErrorCode.unsupportedPlatform,
          message: 'Ezwall Android SDK is supported only on Android builds.',
        ),
      );
      return;
    }

    if (sessionUrl.trim().isEmpty) {
      _emitLocalError(
        listener,
        const EzwallError(
          code: EzwallErrorCode.invalidSessionUrl,
          message: 'sessionUrl must not be empty.',
        ),
      );
      return;
    }

    _activeListener = listener;
    try {
      await _channel.invokeMethod<void>(
        'showOfferwallWithSessionUrl',
        <String, Object?>{'sessionUrl': sessionUrl},
      );
    } on PlatformException catch (e) {
      _activeListener = null;
      _emitLocalError(
        listener,
        EzwallError(
          code: EzwallErrorCode.fromNativeCode(e.code),
          message: e.message ?? 'Failed to open Ezwall session URL.',
        ),
      );
    }
  }

  static void _emitLocalError(EzwallListener? listener, EzwallError error) {
    listener?.onError?.call(error);
    _eventsController.add(EzwallErrorEvent(error));
  }

  /// Normalize and validate an HTTPS origin without path, query, or fragment.
  @visibleForTesting
  static String? normalizeBaseUrl(String raw) {
    final String trimmed = raw.trim().replaceFirst(RegExp(r'/+$'), '');
    if (trimmed.isEmpty) {
      return null;
    }
    final Uri? uri = Uri.tryParse(trimmed);
    if (uri == null || uri.scheme.toLowerCase() != 'https') {
      return null;
    }
    if (uri.host.isEmpty || uri.userInfo.isNotEmpty) {
      return null;
    }
    if (uri.path.isNotEmpty || uri.hasQuery || uri.hasFragment) {
      return null;
    }
    final String host = uri.host.toLowerCase();
    if (!uri.hasPort || uri.port == 443) {
      return 'https://$host';
    }
    if (uri.port < 1 || uri.port > 65535) {
      return null;
    }
    return 'https://$host:${uri.port}';
  }

  @visibleForTesting
  static void resetForTests() {
    _config = const EzwallConfig();
    _activeListener = null;
    _handlerRegistered = false;
  }
}

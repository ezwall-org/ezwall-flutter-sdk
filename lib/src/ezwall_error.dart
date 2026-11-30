/// Error codes returned by the Ezwall Android SDK or Flutter plugin.
enum EzwallErrorCode {
  invalidConfig,
  invalidParameters,
  invalidSessionUrl,
  networkError,
  externalBrowserUnavailable,
  unsupportedPlatform,
  unknown;

  static EzwallErrorCode fromNativeCode(String? rawCode) {
    switch (rawCode?.trim().toUpperCase()) {
      case 'INVALID_CONFIG':
        return EzwallErrorCode.invalidConfig;
      case 'INVALID_PARAMETERS':
        return EzwallErrorCode.invalidParameters;
      case 'INVALID_SESSION_URL':
        return EzwallErrorCode.invalidSessionUrl;
      case 'NETWORK_ERROR':
        return EzwallErrorCode.networkError;
      case 'EXTERNAL_BROWSER_UNAVAILABLE':
        return EzwallErrorCode.externalBrowserUnavailable;
      case 'UNSUPPORTED_PLATFORM':
        return EzwallErrorCode.unsupportedPlatform;
      default:
        return EzwallErrorCode.unknown;
    }
  }
}

/// Error payload delivered to listeners and [Ezwall.events].
class EzwallError {
  final EzwallErrorCode code;
  final String message;

  const EzwallError({
    required this.code,
    required this.message,
  });

  @override
  String toString() => 'EzwallError($code): $message';
}

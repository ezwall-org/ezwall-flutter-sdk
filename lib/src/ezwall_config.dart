/// Global configuration for the Ezwall Android Offerwall SDK.
class EzwallConfig {
  static const String defaultBaseUrl = 'https://ezwall.org';

  /// HTTPS origin of the Ezwall host without path, query, or fragment.
  final String baseUrl;

  /// Whether to read optional Google Advertising ID (GAID) off the main thread.
  /// Set to false for child-directed or Families Policy apps.
  final bool collectGaid;

  const EzwallConfig({
    this.baseUrl = defaultBaseUrl,
    this.collectGaid = true,
  });

  EzwallConfig copyWith({
    String? baseUrl,
    bool? collectGaid,
  }) {
    return EzwallConfig(
      baseUrl: baseUrl ?? this.baseUrl,
      collectGaid: collectGaid ?? this.collectGaid,
    );
  }
}

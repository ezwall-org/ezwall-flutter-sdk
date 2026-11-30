import 'ezwall_view.dart';

/// Optional launch settings for Quick launch mode.
class EzwallOptions {
  final EzwallView view;
  final String? subId1;
  final String? subId2;
  final String? subId3;

  const EzwallOptions({
    this.view = EzwallView.all,
    this.subId1,
    this.subId2,
    this.subId3,
  });
}

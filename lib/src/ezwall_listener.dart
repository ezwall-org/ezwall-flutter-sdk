import 'ezwall_error.dart';

/// Per-launch lifecycle callbacks delivered on the Flutter UI isolate.
class EzwallListener {
  final void Function()? onOpened;
  final void Function()? onClosed;
  final void Function(EzwallError error)? onError;

  const EzwallListener({
    this.onOpened,
    this.onClosed,
    this.onError,
  });
}

/// Broadcast stream event emitted for every offerwall lifecycle transition.
sealed class EzwallEvent {
  const EzwallEvent();
}

final class EzwallOpenedEvent extends EzwallEvent {
  const EzwallOpenedEvent();
}

final class EzwallClosedEvent extends EzwallEvent {
  const EzwallClosedEvent();
}

final class EzwallErrorEvent extends EzwallEvent {
  final EzwallError error;
  const EzwallErrorEvent(this.error);
}

import 'package:ezwall_sdk/ezwall_sdk.dart';
import 'package:flutter/foundation.dart';
import 'package:flutter/services.dart';
import 'package:flutter_test/flutter_test.dart';

void main() {
  TestWidgetsFlutterBinding.ensureInitialized();

  const MethodChannel channel = MethodChannel('gg.ezwall.sdk/methods');
  final List<MethodCall> recordedCalls = <MethodCall>[];

  setUp(() {
    recordedCalls.clear();
    Ezwall.resetForTests();
    debugDefaultTargetPlatformOverride = TargetPlatform.android;

    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, (MethodCall call) async {
      recordedCalls.add(call);
      return null;
    });
  });

  tearDown(() {
    debugDefaultTargetPlatformOverride = null;
    TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .setMockMethodCallHandler(channel, null);
  });

  test('configure normalizes HTTPS origin and invokes native channel', () async {
    await Ezwall.configure(
      const EzwallConfig(baseUrl: 'HTTPS://Dev.Ezwall.org/', collectGaid: false),
    );

    expect(Ezwall.config.baseUrl, 'https://dev.ezwall.org');
    expect(Ezwall.config.collectGaid, isFalse);
    expect(recordedCalls.length, 1);
    expect(recordedCalls.first.method, 'configure');
    expect(recordedCalls.first.arguments, <String, Object?>{
      'baseUrl': 'https://dev.ezwall.org',
      'collectGaid': false,
    });
  });

  test('configure rejects non-HTTPS or path-bearing baseUrl', () async {
    await expectLater(
      () => Ezwall.configure(const EzwallConfig(baseUrl: 'http://ezwall.org')),
      throwsArgumentError,
    );
    await expectLater(
      () => Ezwall.configure(const EzwallConfig(baseUrl: 'https://ezwall.org/wall')),
      throwsArgumentError,
    );
    expect(recordedCalls, isEmpty);
  });

  test('showOfferwall forwards parameters and delivers onOpened, onClosed, onError', () async {
    int opened = 0;
    int closed = 0;
    final List<EzwallError> errors = <EzwallError>[];
    final List<EzwallEvent> streamEvents = <EzwallEvent>[];
    final sub = Ezwall.events.listen(streamEvents.add);
    addTearDown(sub.cancel);

    await Ezwall.showOfferwall(
      placementId: '11111111-1111-4111-8111-111111111111',
      externalUserId: 'player-42',
      options: const EzwallOptions(
        view: EzwallView.offers,
        subId1: 'store',
      ),
      listener: EzwallListener(
        onOpened: () => opened++,
        onClosed: () => closed++,
        onError: errors.add,
      ),
    );

    expect(recordedCalls.length, 1);
    expect(recordedCalls.first.method, 'showOfferwall');
    expect(recordedCalls.first.arguments, <String, Object?>{
      'placementId': '11111111-1111-4111-8111-111111111111',
      'externalUserId': 'player-42',
      'view': 'OFFERS',
      'subId1': 'store',
      'subId2': null,
      'subId3': null,
    });

    // Simulate native -> Dart lifecycle events.
    const StandardMethodCodec codec = StandardMethodCodec();
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      channel.name,
      codec.encodeMethodCall(const MethodCall('onOpened')),
      (_) {},
    );
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      channel.name,
      codec.encodeMethodCall(const MethodCall('onError', <String, Object?>{
        'code': 'NETWORK_ERROR',
        'message': 'Offline',
      })),
      (_) {},
    );
    await TestDefaultBinaryMessengerBinding.instance.defaultBinaryMessenger
        .handlePlatformMessage(
      channel.name,
      codec.encodeMethodCall(const MethodCall('onClosed')),
      (_) {},
    );

    await Future<void>.delayed(Duration.zero);
    expect(opened, 1);
    expect(closed, 1);
    expect(errors.length, 1);
    expect(errors.first.code, EzwallErrorCode.networkError);
    expect(streamEvents.length, 3);
    expect(streamEvents[0], isA<EzwallOpenedEvent>());
    expect(streamEvents[1], isA<EzwallErrorEvent>());
    expect(streamEvents[2], isA<EzwallClosedEvent>());
  });

  test('showOfferwall reports unsupportedPlatform on iOS without calling Android channel', () async {
    debugDefaultTargetPlatformOverride = TargetPlatform.iOS;
    EzwallError? captured;

    await Ezwall.showOfferwall(
      placementId: '11111111-1111-4111-8111-111111111111',
      externalUserId: 'player-1',
      listener: EzwallListener(onError: (EzwallError e) => captured = e),
    );

    expect(recordedCalls, isEmpty);
    expect(captured?.code, EzwallErrorCode.unsupportedPlatform);
  });

  test('showOfferwallWithSessionUrl validates blank URL locally', () async {
    EzwallError? captured;

    await Ezwall.showOfferwallWithSessionUrl(
      sessionUrl: '   ',
      listener: EzwallListener(onError: (EzwallError e) => captured = e),
    );

    expect(recordedCalls, isEmpty);
    expect(captured?.code, EzwallErrorCode.invalidSessionUrl);
  });
}

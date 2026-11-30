import 'package:ezwall_sdk/ezwall_sdk.dart';
import 'package:flutter/widgets.dart';

void main() {
  runApp(const EzwallExampleApp());
}

class EzwallExampleApp extends StatefulWidget {
  const EzwallExampleApp({super.key});

  @override
  State<EzwallExampleApp> createState() => _EzwallExampleAppState();
}

class _EzwallExampleAppState extends State<EzwallExampleApp> {
  String _status = 'Ready';

  @override
  void initState() {
    super.initState();
    Ezwall.configure(
      const EzwallConfig(
        baseUrl: EzwallConfig.defaultBaseUrl,
        collectGaid: true,
      ),
    );
  }

  Future<void> _openWall() async {
    await Ezwall.showOfferwall(
      placementId: '11111111-1111-4111-8111-111111111111',
      externalUserId: 'demo-user-123',
      options: const EzwallOptions(
        view: EzwallView.all,
        subId1: 'home_tab',
      ),
      listener: EzwallListener(
        onOpened: () => setState(() => _status = 'Offerwall opened'),
        onClosed: () {
          setState(() => _status = 'Offerwall closed, refresh user balance now');
        },
        onError: (EzwallError error) {
          setState(() => _status = 'Error: ${error.code.name} (${error.message})');
        },
      ),
    );
  }

  @override
  Widget build(BuildContext context) {
    return Directionality(
      textDirection: TextDirection.ltr,
      child: ColoredBox(
        color: const Color(0xFFFFFFFF),
        child: Center(
          child: Column(
            mainAxisSize: MainAxisSize.min,
            children: <Widget>[
              Text(
                _status,
                style: const TextStyle(color: Color(0xFF183B56), fontSize: 16),
              ),
              const SizedBox(height: 16),
              GestureDetector(
                onTap: _openWall,
                child: const DecoratedBox(
                  decoration: BoxDecoration(
                    color: Color(0xFF20D472),
                    borderRadius: BorderRadius.all(Radius.circular(12)),
                  ),
                  child: Padding(
                    padding: EdgeInsets.symmetric(horizontal: 24, vertical: 12),
                    child: Text(
                      'Earn Rewards',
                      style: TextStyle(color: Color(0xFFFFFFFF), fontSize: 16),
                    ),
                  ),
                ),
              ),
            ],
          ),
        ),
      ),
    );
  }
}

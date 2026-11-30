/// Offerwall sections displayed to the user.
enum EzwallView {
  all('ALL'),
  offers('OFFERS'),
  surveys('SURVEYS');

  final String wireName;
  const EzwallView(this.wireName);
}

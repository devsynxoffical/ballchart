/// The app's name and website. Text on screen, in PDFs and in links reads it
/// from here. The name under the icon is set in the Android manifest and
/// `ios/Runner/Info.plist`.
abstract final class Brand {
  static const String name = 'FiveCourt';
  static const String nameUpper = 'FIVECOURT';
  static const String domain = 'fivecourt.com';
  static const String website = 'https://$domain';
}

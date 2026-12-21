import 'package:tap_console/services/settings_api_service.dart';
import 'package:flutter_test/flutter_test.dart';

/// What a settings save actually sends. The rule is that a screen editing one
/// knob never touches another, and the menu password is where breaking it
/// would hurt: null means "take it off", so sending the key unconditionally
/// would make every save of the service charge unlock the guest tablets.
void main() {
  test('sends only what the caller asked to change', () {
    expect(settingsPatchBody(serviceTaxPercent: 10), {'serviceTaxPercent': 10});
  });

  test('a save of something else does not mention the password', () {
    final body = settingsPatchBody(serviceTaxPercent: 10, bookingFee: 20);

    expect(body.containsKey('menuPassword'), isFalse);
    expect(body, {'serviceTaxPercent': 10, 'bookingFee': 20});
  });

  test('a new password goes under its own key', () {
    final body = settingsPatchBody(
      setMenuPassword: true,
      menuPassword: 'ofisiant2026',
    );

    expect(body, {'menuPassword': 'ofisiant2026'});
  });

  test('clearing it sends the key with nothing in it', () {
    // Which is what tells the server to take the password off, as opposed to
    // leaving it alone.
    final body = settingsPatchBody(setMenuPassword: true, menuPassword: null);

    expect(body.containsKey('menuPassword'), isTrue);
    expect(body['menuPassword'], isNull);
  });

  test('a booking fee of zero is still a figure, not an omission', () {
    // Zero means "a booking costs nothing" and has to reach the server;
    // leaving it out would mean "do not touch it".
    expect(settingsPatchBody(bookingFee: 0), {'bookingFee': 0.0});
  });

  test('an empty printer address is sent, because it means "none"', () {
    expect(settingsPatchBody(setReceiptPrinter: true, receiptPrinterIp: null), {
      'receiptPrinterIp': '',
    });
  });

  test('the receipt paper width goes only when it is given', () {
    expect(settingsPatchBody(receiptPaperWidth: 58), {'receiptPaperWidth': 58});
    expect(
      settingsPatchBody(
        receiptPrinterLanguage: 'ru',
      ).containsKey('receiptPaperWidth'),
      isFalse,
    );
  });

  test('the receipt printer model goes only when it is given', () {
    expect(settingsPatchBody(receiptPrinterModel: 'zywell'), {
      'receiptPrinterModel': 'zywell',
    });
    expect(
      settingsPatchBody(
        receiptPrinterLanguage: 'ru',
      ).containsKey('receiptPrinterModel'),
      isFalse,
    );
  });

  test('the delay percent goes only when it was set (#170)', () {
    expect(settingsPatchBody(delayPercent: 50), {'delayPercent': 50});
    expect(settingsPatchBody(delayPercent: 0), {'delayPercent': 0});
    expect(
      settingsPatchBody(serviceTaxPercent: 10).containsKey('delayPercent'),
      isFalse,
    );
  });

  test('an older box without the field reads as null (#170)', () {
    expect(BranchSettings.fromJson({}).delayPercent, isNull);
    expect(BranchSettings.fromJson({'delayPercent': 25}).delayPercent, 25);
  });
}

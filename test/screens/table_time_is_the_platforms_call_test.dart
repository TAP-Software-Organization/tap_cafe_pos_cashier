import 'package:flutter_test/flutter_test.dart';
import 'package:tap_console/screens/system_settings/shared/system_settings_section.dart';

/// Кому показывать «Время столов» в настройках кафе.
///
/// Признака «здесь бильярд» раньше не было: им служило наличие правила цены,
/// то есть настройка, которую кафе заводило себе само. Кассир любого кафе
/// видел вкладку и мог завести тариф, которого ему никто не продавал. Теперь
/// решает платформа, касса слушается, а бокс отказывает 403 тому, кто
/// попробует в обход.
void main() {
  List<SystemSettingsSection> sections({
    bool canManageSettings = true,
    bool sellsTableTime = false,
  }) => visibleSystemSettingsSections(
    canViewMenu: true,
    canManageSettings: canManageSettings,
    sellsTableTime: sellsTableTime,
  );

  test('кафе без бильярда раздела «Время столов» не видит', () {
    expect(sections(), isNot(contains(SystemSettingsSection.tableTariffs)));
  });

  test('кафе, которому платформа включила время, раздел видит', () {
    expect(
      sections(sellsTableTime: true),
      contains(SystemSettingsSection.tableTariffs),
    );
  });

  test('без права на настройки раздела нет и у бильярдной', () {
    expect(
      sections(canManageSettings: false, sellsTableTime: true),
      isNot(contains(SystemSettingsSection.tableTariffs)),
    );
  });

  test('остальные разделы флаг не трогает', () {
    expect(sections(), contains(SystemSettingsSection.printers));
    expect(sections(), contains(SystemSettingsSection.delivery));
    expect(sections(), contains(SystemSettingsSection.serverAddress));
  });
}

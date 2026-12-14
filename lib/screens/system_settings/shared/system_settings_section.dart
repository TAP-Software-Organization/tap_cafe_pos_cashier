/// The areas of the System settings tab.
///
/// The four branch settings below used to live under Manage, next to the
/// categories and the combos. They are not what the kitchen sells, though —
/// they are how the cafe runs: what it charges on top of a bill, how far it
/// delivers, when it is open, whether it is taking orders at all. Manage is
/// for the menu; this tab is for the cafe and the hardware around it, which
/// is where somebody looks for them.
enum SystemSettingsSection {
  printers,
  serviceCharge,
  delivery,
  openingHours,
  ordering,
  tableTariffs,
  menuPassword,
  serverAddress,
}

/// Какие разделы показывать этому человеку в этом кафе.
///
/// Отдельной функцией, потому что ответ зависит от двух разных вещей: прав
/// человека и того, что платформа включила филиалу. «Время столов» — второе:
/// признака «здесь бильярд» раньше не было вовсе, им служило наличие правила
/// цены, то есть настройка, которую кафе заводило себе само.
List<SystemSettingsSection> visibleSystemSettingsSections({
  required bool canViewMenu,
  required bool canManageSettings,
  required bool sellsTableTime,
}) => [
  if (canViewMenu || canManageSettings) SystemSettingsSection.printers,
  if (canManageSettings) SystemSettingsSection.serviceCharge,
  if (canManageSettings) SystemSettingsSection.delivery,
  if (canManageSettings) SystemSettingsSection.openingHours,
  if (canManageSettings) SystemSettingsSection.ordering,
  if (canManageSettings && sellsTableTime) SystemSettingsSection.tableTariffs,
  // Both of these were on the printers page for everyone who could open it,
  // with the right deciding only whether they could be changed.
  SystemSettingsSection.menuPassword,
  SystemSettingsSection.serverAddress,
];

; Установщик кассовой консоли под Windows.
;
; flutter build windows отдаёт не exe, а папку: сам tap_console.exe рядом с
; десятком DLL и каталогом data\. Скопировать оттуда один файл нельзя — он не
; запустится. Этот скрипт пакует папку целиком в обычный setup.exe с ярлыком,
; записью в «Программы и компоненты» и деинсталлятором.
;
; Собирать так (на Windows, из корня проекта):
;   flutter build windows --release ^
;     --dart-define=APP_ENV=dev ^
;     --dart-define=API_BASE_URL=http://192.168.2.105:3000
;   iscc windows\installer\tap_console.iss
;
; Готовый установщик ляжет в build\windows\installer\.
;
; Рядом со скриптом нужен redist\VC_redist.x64.exe — его качает сборка в CI.
; Без него iscc откажется компилировать: это не украшение, а рантайм, без
; которого приложение не стартует на чистой Windows.

#define AppName "Zakazet Cashier"
#define AppPublisher "Zakazet"
; Имя exe не меняется: его помнит уже установленная версия, и переименование
; превратило бы обновление в установку рядом со старой.
#define AppExeName "tap_console.exe"

; Версию передаёт сборщик: iscc /DAppVersion=1.0.5 ... — иначе берём
; запасную, чтобы скрипт можно было запустить руками.
#ifndef AppVersion
  #define AppVersion "1.0.5"
#endif

; Куда flutter build windows кладёт результат, относительно этого файла.
#define BuildDir "..\..\build\windows\x64\runner\Release"

[Setup]
; Идентификатор обновления. Менять его нельзя: по нему установщик понимает,
; что ставит новую версию поверх старой, а не вторую копию рядом.
AppId={{8F3A1C42-6B7D-4E59-9A21-0C5E8D14B7F3}
AppName={#AppName}
AppVersion={#AppVersion}
AppVerName={#AppName} {#AppVersion}
AppPublisher={#AppPublisher}
; Папка меняется вместе с именем только для новой установки: при обновлении
; Inno берёт прежний путь по AppId (UsePreviousAppDir по умолчанию включён),
; так что установленная касса остаётся там, где стояла.
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
; Касса ставится один раз и на всю машину, а не в профиль кассира.
PrivilegesRequired=admin
OutputDir=..\..\build\windows\installer
OutputBaseFilename=ZakazetCashier-{#AppVersion}-setup
SetupIconFile=..\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExeName}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
; Flutter собирает только 64-битное приложение. x64compatible понимает
; Inno Setup 6.3 и новее; на более старом компиляторе замени на x64.
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

[Languages]
Name: "russian"; MessagesFile: "compiler:Languages\Russian.isl"
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"
; Касса должна подниматься сама после перезагрузки — свет моргнул, смена
; продолжается. По умолчанию выключено: решает тот, кто ставит.
Name: "startup"; Description: "Запускать при входе в систему"; GroupDescription: "Автозапуск:"; Flags: unchecked

; Без этого касса неработоспособна на сенсорном экране: Flutter привязывает
; редактируемый TSF-документ к окну при первом же заходе в текстовое поле и
; больше не отвязывает, после чего Windows считает редактором всё окно и
; поднимает клавиатуру от любого касания (flutter/flutter#99050, открыт с
; 2022-го, починка не вышла ни в одном релизе). Клавиатуру приложение зовёт
; само, когда касаются поля, — автопоказ системы ему только мешает.
Name: "oskoff"; Description: "Отключить автопоказ сенсорной клавиатуры Windows (нужен перезаход в систему)"; GroupDescription: "Сенсорная клавиатура:"

[Registry]
; Значение читается при входе в систему, поэтому действует не сразу — после
; установки кассу надо перезагрузить или перезайти.
;
; HKCU — ветка того пользователя, от которого запущен установщик. Установщик
; просит права администратора, так что если кассу ставят из другой учётной
; записи, значение попадёт не туда, и кассиру придётся выключить автопоказ
; у себя: Параметры → Время и язык → Ввод → Сенсорная клавиатура.
;
; При удалении значение стирается, и Windows возвращается к своему обычному
; поведению.
Root: HKCU; Subkey: "Software\Microsoft\TabletTip\1.7"; ValueType: dword; ValueName: "EnableDesktopModeAutoInvoke"; ValueData: 0; Flags: uninsdeletevalue; Tasks: oskoff

[Files]
; Рекурсивно вся папка сборки: exe, DLL Flutter, плагины и data\ с ресурсами.
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

; Рантайм Visual C++. Flutter собирает нативный exe, который тянет
; MSVCP140.dll и vcruntime140.dll, причём той версии, которой его собрали.
; Кладём установщик Microsoft во временную папку и запускаем всегда — он
; сам разберётся, надо ли что-то делать.
Source: "redist\VC_redist.x64.exe"; DestDir: "{tmp}"; Flags: deleteafterinstall

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExeName}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExeName}"; Tasks: desktopicon
Name: "{commonstartup}\{#AppName}"; Filename: "{app}\{#AppExeName}"; Tasks: startup

[Run]
; Одной строкой: переносов через обратный слэш Inno Setup в параметрах
; записи не понимает, и скрипт просто не скомпилируется.
Filename: "{tmp}\VC_redist.x64.exe"; Parameters: "/install /quiet /norestart"; StatusMsg: "Установка компонентов Visual C++..."

Filename: "{app}\{#AppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(AppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; Flutter пишет рядом с exe свой кэш; без этого после удаления остаётся мусор.
Type: filesandordirs; Name: "{app}\data"

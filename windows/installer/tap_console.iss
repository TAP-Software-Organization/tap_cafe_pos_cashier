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

#define AppName "TAP Console"
#define AppPublisher "TAP Software"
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
DefaultDirName={autopf}\{#AppName}
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
; Касса ставится один раз и на всю машину, а не в профиль кассира.
PrivilegesRequired=admin
OutputDir=..\..\build\windows\installer
OutputBaseFilename=TAPConsole-{#AppVersion}-setup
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

[Files]
; Рекурсивно вся папка сборки: exe, DLL Flutter, плагины и data\ с ресурсами.
Source: "{#BuildDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\{#AppName}"; Filename: "{app}\{#AppExeName}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExeName}"; Tasks: desktopicon
Name: "{commonstartup}\{#AppName}"; Filename: "{app}\{#AppExeName}"; Tasks: startup

[Run]
Filename: "{app}\{#AppExeName}"; Description: "{cm:LaunchProgram,{#StringChange(AppName, '&', '&&')}}"; Flags: nowait postinstall skipifsilent

[UninstallDelete]
; Flutter пишет рядом с exe свой кэш; без этого после удаления остаётся мусор.
Type: filesandordirs; Name: "{app}\data"

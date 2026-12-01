; Phoebix installer (Inno Setup 6). Built by tool\release_windows.ps1, which passes:
;   /DAppVersion=2.0.0   /DSourceDir=<folder with Phoebix.exe, its DLLs and data\>   /DOutDir=<release folder>
; Installs per user by default (no admin rights needed); an administrator can choose "all users".
; The pharmacy's data, backups and licence live in %LOCALAPPDATA%\Phoebix and are never removed by
; uninstall or upgrade.

#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\build\release\stage"
#endif
#ifndef OutDir
  #define OutDir "..\build\release"
#endif

[Setup]
; Never change AppId: it is how Windows recognises an upgrade of the same program (the Python 1.x
; releases used it too, so 2.0 installs over them).
AppId={{C77BB540-CA3D-4124-8563-553648379E95}
AppName=Phoebix Pharmacy
AppVersion={#AppVersion}
AppVerName=Phoebix Pharmacy {#AppVersion}
AppPublisher=Phoebix
DefaultDirName={autopf}\Phoebix
DefaultGroupName=Phoebix
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
WizardStyle=modern
Compression=lzma2/max
SolidCompression=yes
OutputDir={#OutDir}
OutputBaseFilename=Phoebix-Setup-{#AppVersion}
UninstallDisplayName=Phoebix Pharmacy
UninstallDisplayIcon={app}\Phoebix.exe
VersionInfoVersion={#AppVersion}
VersionInfoProductName=Phoebix Pharmacy
VersionInfoDescription=Phoebix Pharmacy setup
; Close a running Phoebix before replacing it (Phoebix holds this mutex while open: windows/runner/main.cpp).
AppMutex=Local\PhoebixDesktopApp
CloseApplications=yes
RestartApplications=no
SetupIconFile=..\windows\runner\resources\app_icon.ico

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[InstallDelete]
; The Flutter app's files are replaced as a set: drop the previous version's data folder first.
Type: filesandordirs; Name: "{app}\data"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "README-client.txt"; DestDir: "{app}"; DestName: "README.txt"; Flags: ignoreversion isreadme

[Icons]
Name: "{autoprograms}\Phoebix"; Filename: "{app}\Phoebix.exe"; Comment: "Phoebix pharmacy billing and stock"
Name: "{autodesktop}\Phoebix"; Filename: "{app}\Phoebix.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\Phoebix.exe"; Description: "{cm:LaunchProgram,Phoebix}"; Flags: nowait postinstall skipifsilent

[Messages]
UninstalledAll=Phoebix was removed from your computer.%n%nYour pharmacy data, backups and licence were kept in %LOCALAPPDATA%\Phoebix, so reinstalling Phoebix brings everything back. Delete that folder only if you are sure you no longer need the data.

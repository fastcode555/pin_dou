; Inno Setup script for the Windows installer. CI runs:
;   iscc /DAppVersion=1.2.3 /DSourceDir=build\windows\x64\runner\Release /DOutputBase=pindou-1.2.3-windows-setup windows\installer.iss
#ifndef AppVersion
  #define AppVersion "0.0.0"
#endif
#ifndef SourceDir
  #define SourceDir "..\build\windows\x64\runner\Release"
#endif
#ifndef OutputBase
  #define OutputBase "pindou-windows-setup"
#endif

[Setup]
AppId={{6F1B3C52-8E0A-4B7D-9C11-5A2E7F3D8B90}
AppName=拼豆图纸
AppVersion={#AppVersion}
AppPublisher=拼豆图纸
DefaultDirName={autopf}\拼豆图纸
DefaultGroupName=拼豆图纸
UninstallDisplayIcon={app}\pin_dou.exe
OutputDir=..\dist
OutputBaseFilename={#OutputBase}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
PrivilegesRequiredOverridesAllowed=dialog

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\拼豆图纸"; Filename: "{app}\pin_dou.exe"
Name: "{group}\卸载拼豆图纸"; Filename: "{uninstallexe}"
Name: "{autodesktop}\拼豆图纸"; Filename: "{app}\pin_dou.exe"; Tasks: desktopicon

[Run]
Filename: "{app}\pin_dou.exe"; Description: "{cm:LaunchProgram,拼豆图纸}"; Flags: nowait postinstall skipifsilent

; Makes one setup program for Windows. package-windows.jl passes the version.
#ifndef Version
  #define Version "0.0.0"
#endif

[Setup]
AppId={{B1B54B0D-6B38-4D0C-9E53-5B7E2C0D6A41}
AppName=Wonderwerk
AppVersion={#Version}
AppPublisherURL=https://github.com/amanica/Wonderwerk
; Installs for one user, so that nobody needs an administrator's password.
PrivilegesRequired=lowest
DefaultDirName={autopf}\Wonderwerk
DisableProgramGroupPage=yes
DisableDirPage=auto
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
MinVersion=10.0
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayIcon={app}\bin\wonderwerk.exe
OutputDir=..\dist\windows
OutputBaseFilename=wonderwerk-windows-x86_64-setup

[Tasks]
Name: desktop; Description: "{cm:CreateDesktopIcon}"; Flags: unchecked

[InstallDelete]
; Libraries of an older version would otherwise stay behind.
Type: filesandordirs; Name: "{app}\bin"

[Files]
Source: "..\dist\windows\wonderwerk\*"; DestDir: "{app}"; Flags: recursesubdirs ignoreversion

[Icons]
Name: "{autoprograms}\Wonderwerk"; Filename: "{app}\bin\wonderwerk.exe"
Name: "{autodesktop}\Wonderwerk"; Filename: "{app}\bin\wonderwerk.exe"; Tasks: desktop

[Run]
Filename: "{app}\bin\wonderwerk.exe"; Description: "{cm:LaunchProgram,Wonderwerk}"; Flags: nowait postinstall skipifsilent

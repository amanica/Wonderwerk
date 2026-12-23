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
SetupIconFile=wonderwerk.ico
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
; The game updating itself installs quietly, and then plays the new version.
Filename: "{app}\bin\wonderwerk.exe"; Flags: nowait; Check: IsUpdate

[Code]
function IsUpdate: Boolean;
begin
  Result := ExpandConstant('{param:UPDATE|no}') = 'yes';
end;

// Everything in the folder of saved games but the logs: the progress of each adventure.
procedure DeleteProgress(Saves: String);
var
  Found: TFindRec;
begin
  if FindFirst(Saves + '\*', Found) then
  try
    repeat
      if (Found.Name <> '.') and (Found.Name <> '..') and (CompareText(Found.Name, 'log') <> 0) then
        DelTree(Saves + '\' + Found.Name, True, True, True);
    until not FindNext(Found);
  finally
    FindClose(Found);
  end;
end;

// The uninstaller takes out only what it installed: it asks about what the player made. Quietly, it keeps all.
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  Saves: String;
begin
  if (CurUninstallStep <> usPostUninstall) or UninstallSilent then
    Exit;
  Saves := ExpandConstant('{%USERPROFILE}') + '\.wonderwerk';
  if not DirExists(Saves) then
    Exit;
  if MsgBox('Keep your saved progress, to play on if you install it again?', mbConfirmation, MB_YESNO) = IDNO then
    DeleteProgress(Saves);
  if DirExists(Saves + '\log') then
    if MsgBox('Keep the logs of how you played?', mbConfirmation, MB_YESNO) = IDNO then
      DelTree(Saves + '\log', True, True, True);
  RemoveDir(Saves);
end;

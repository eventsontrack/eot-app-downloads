#define AppName "Events On Track"
#define AppPublisher "Events On Track"
#define AppExeName "EventsOnTrack.exe"
#define AppVersion GetEnv("EOT_VERSION")
#define SourceDir GetEnv("EOT_WINDOWS_BUNDLE")
#define OutputDir GetEnv("EOT_PACKAGE_OUTPUT")
#define OutputBaseFilename GetEnv("EOT_WINDOWS_SETUP_NAME")

[Setup]
AppId={{24D50C94-EA24-4C7A-A2E6-20C7A47A4C36}}
AppName={#AppName}
AppVersion={#AppVersion}
AppPublisher={#AppPublisher}
AppPublisherURL=https://www.instagram.com/eventsontrack.in/
AppSupportURL=https://www.instagram.com/eventsontrack.in/
DefaultDirName={localappdata}\Programs\Events On Track
DefaultGroupName={#AppName}
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
ArchitecturesAllowed=x64
ArchitecturesInstallIn64BitMode=x64
OutputDir={#OutputDir}
OutputBaseFilename={#OutputBaseFilename}
SetupIconFile=..\..\windows\runner\resources\app_icon.ico
UninstallDisplayIcon={app}\{#AppExeName}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
CloseApplications=yes
RestartApplications=no
Uninstallable=yes
ChangesAssociations=no

[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; GroupDescription: "Additional shortcuts:"; Flags: unchecked

[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{autoprograms}\{#AppName}"; Filename: "{app}\{#AppExeName}"
Name: "{autodesktop}\{#AppName}"; Filename: "{app}\{#AppExeName}"; Tasks: desktopicon

[Run]
Filename: "{app}\{#AppExeName}"; Description: "Launch {#AppName}"; Flags: nowait postinstall skipifsilent

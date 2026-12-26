#ifndef AppVersion
  #error AppVersion is required
#endif
#ifndef SourceDir
  #error SourceDir is required
#endif
[Setup]
#ifdef InternalBuild
AppId={{F163486A-775C-4B14-8943-4A69FF90E91F}
AppName=风灵音乐 · Sylphy Music (Internal)
DefaultDirName={localappdata}\Programs\Sylphy Music Internal
DefaultGroupName=Sylphy Music (Internal)
OutputBaseFilename=sylphy-music-internal-setup
#else
AppId={{66A88B7D-9972-4867-B1D4-C1693F5EA4C0}
AppName=风灵音乐 · Sylphy Music
DefaultDirName={localappdata}\Programs\Sylphy Music
DefaultGroupName=Sylphy Music
OutputBaseFilename=sylphy-music-setup
#endif
AppVersion={#AppVersion}
VersionInfoVersion={#AppNumericVersion}
AppPublisher=Sylphy Music
AppPublisherURL=https://github.com/ymltsh/SylphyMusic
PrivilegesRequired=lowest
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
OutputDir={#OutputDir}
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
UninstallDisplayIcon={app}\sylphy_music.exe
CloseApplications=yes
RestartApplications=no
LicenseFile=..\..\LICENSE
[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"
[Tasks]
Name: "desktopicon"; Description: "Create a desktop shortcut"; Flags: unchecked
[Files]
Source: "{#SourceDir}\*"; DestDir: "{app}"; Excludes: "*.pdb,*.zip"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "..\..\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "..\..\LICENSES\*.txt"; DestDir: "{app}\LICENSES"; Flags: ignoreversion
Source: "..\..\docs\THIRD_PARTY_LICENSES.txt"; DestDir: "{app}\docs"; Flags: ignoreversion
Source: "..\..\docs\NATIVE_DEPENDENCIES.md"; DestDir: "{app}\docs"; Flags: ignoreversion
Source: "..\..\docs\native_licenses\*"; DestDir: "{app}\docs\native_licenses"; Flags: ignoreversion recursesubdirs createallsubdirs
[Icons]
Name: "{group}\Sylphy Music"; Filename: "{app}\sylphy_music.exe"
#ifdef InternalBuild
Name: "{autodesktop}\Sylphy Music (Internal)"; Filename: "{app}\sylphy_music.exe"; Tasks: desktopicon
#else
Name: "{autodesktop}\Sylphy Music"; Filename: "{app}\sylphy_music.exe"; Tasks: desktopicon
#endif
[Run]
Filename: "{app}\sylphy_music.exe"; Description: "Launch Sylphy Music"; Flags: nowait postinstall skipifsilent
; No user-data deletion: updates/uninstall preserve the application support directory.

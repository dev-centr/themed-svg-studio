; Inno Setup script for Themed SVG Studio (GUI + CLI).
; Invoked by build-installer.ps1:
;   ISCC /DAppVersion=0.1.1 /DArch=x64 /DSourceDir=... themed-svg-studio.iss
#ifndef AppVersion
  #define AppVersion "0.1.0"
#endif
#ifndef Arch
  #define Arch "x64"
#endif
#ifndef SourceDir
  #define SourceDir "..\..\dist\themed-svg-studio-0.1.0-windows-x64"
#endif
#ifndef OutputDir
  #define OutputDir "..\..\dist"
#endif

[Setup]
AppId={{8F4E2A1B-3C5D-4E6F-9A0B-1C2D3E4F5A6B}
AppName=Themed SVG Studio
AppVersion={#AppVersion}
AppPublisher=DevCentr
AppPublisherURL=https://github.com/dev-centr/themed-svg-studio
AppSupportURL=https://docs.devcentr.org/themed-svg-studio/
DefaultDirName={autopf}\Themed SVG Studio
DefaultGroupName=Themed SVG Studio
DisableProgramGroupPage=yes
PrivilegesRequired=lowest
PrivilegesRequiredOverridesAllowed=dialog
OutputDir={#OutputDir}
OutputBaseFilename=themed-svg-studio-{#AppVersion}-windows-{#Arch}-setup
Compression=lzma2
SolidCompression=yes
WizardStyle=modern
LicenseFile={#SourceDir}\LICENSE
ChangesEnvironment=yes
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible
UninstallDisplayName=Themed SVG Studio {#AppVersion}
UninstallDisplayIcon={app}\themed-svg-studio.exe

[Tasks]
Name: "desktopicon"; Description: "{cm:CreateDesktopIcon}"; GroupDescription: "{cm:AdditionalIcons}"; Flags: unchecked
Name: "registercli"; Description: "Register themed-svg-studio-cli in OpenShell shims (recommended)"; GroupDescription: "Command line:"; Flags: checkedonce

[Files]
Source: "{#SourceDir}\themed-svg-studio.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\themed-svg-studio-cli.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\README.adoc"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\CHANGELOG.adoc"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\LICENSE"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\VERSION"; DestDir: "{app}"; Flags: ignoreversion
; OpenShellOrg CLI Shims (SH-n): canonical shim dir, not per-app PATH
Source: "{#SourceDir}\osh-shim.exe"; DestDir: "{app}"; Flags: ignoreversion
Source: "{#SourceDir}\register-osh-shim.ps1"; DestDir: "{app}"; Flags: ignoreversion

[Icons]
Name: "{autoprograms}\Themed SVG Studio"; Filename: "{app}\themed-svg-studio.exe"
Name: "{autodesktop}\Themed SVG Studio"; Filename: "{app}\themed-svg-studio.exe"; Tasks: desktopicon

[Run]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\register-osh-shim.ps1"" -Action Register -Command ""themed-svg-studio-cli"" -TargetExe ""{app}\themed-svg-studio-cli.exe"" -StubExe ""{app}\osh-shim.exe"" -Owner ""themed-svg-studio"" -Package ""org.devcentr.themed-svg-studio"" -PackageVersion ""{#AppVersion}"" -Scope User"; Flags: runhidden waituntilterminated; Tasks: registercli
Filename: "{app}\themed-svg-studio.exe"; Description: "{cm:LaunchProgram,Themed SVG Studio}"; Flags: nowait postinstall skipifsilent

[UninstallRun]
Filename: "{sys}\WindowsPowerShell\v1.0\powershell.exe"; Parameters: "-NoProfile -ExecutionPolicy Bypass -File ""{app}\register-osh-shim.ps1"" -Action Unregister -Command ""themed-svg-studio-cli"" -Owner ""themed-svg-studio"" -Scope User"; Flags: runhidden waituntilterminated; RunOnceId: "UnregisterOshShim_themed_svg_studio_cli"
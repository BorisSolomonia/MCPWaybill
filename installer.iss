; Inno Setup Script for RS.ge Waybill MCP Server
; This creates a professional Windows installer

#define MyAppName "RS.ge Waybill MCP Server"
#define MyAppVersion "2.4"
#define MyAppPublisher "RS.ge Integration Team"
#define MyAppURL "https://rs.ge"
#define MyAppExeName "install.ps1"

[Setup]
; Basic information
AppId={{A8F3D9E2-4B5C-4D6E-8F7A-9B8C7D6E5F4A}
AppName={#MyAppName}
AppVersion={#MyAppVersion}
AppPublisher={#MyAppPublisher}
AppPublisherURL={#MyAppURL}
AppSupportURL={#MyAppURL}
AppUpdatesURL={#MyAppURL}

; Installation directories
DefaultDirName={autopf}\RSWaybillMCP
DefaultGroupName={#MyAppName}
DisableProgramGroupPage=yes

; Output
OutputDir=installer-output
OutputBaseFilename=RS-Waybill-MCP-Setup
Compression=lzma2/ultra64
SolidCompression=yes

; Modern UI
WizardStyle=modern

; Privileges
PrivilegesRequired=admin
PrivilegesRequiredOverridesAllowed=dialog

; Architecture
ArchitecturesAllowed=x64compatible
ArchitecturesInstallIn64BitMode=x64compatible

; Misc
DisableWelcomePage=no

[Languages]
Name: "english"; MessagesFile: "compiler:Default.isl"

[Files]
; Core application files
Source: "dist\*"; DestDir: "{app}\dist"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "config\*"; DestDir: "{app}\config"; Flags: ignoreversion recursesubdirs createallsubdirs
Source: "docs\*"; DestDir: "{app}\docs"; Flags: ignoreversion recursesubdirs createallsubdirs

; Docker files
Source: "Dockerfile"; DestDir: "{app}"; Flags: ignoreversion
Source: "docker-compose.yml"; DestDir: "{app}"; Flags: ignoreversion
Source: ".dockerignore"; DestDir: "{app}"; Flags: ignoreversion

; Configuration files
Source: ".env.example"; DestDir: "{app}"; Flags: ignoreversion
Source: "package.json"; DestDir: "{app}"; Flags: ignoreversion
Source: "package-lock.json"; DestDir: "{app}"; Flags: ignoreversion

; Scripts
Source: "install.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "install.sh"; DestDir: "{app}"; Flags: ignoreversion
Source: "configure-claude.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "cleanup.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "create-distribution.ps1"; DestDir: "{app}"; Flags: ignoreversion
Source: "create-distribution.sh"; DestDir: "{app}"; Flags: ignoreversion
Source: "check-virtualization.ps1"; DestDir: "{app}"; Flags: ignoreversion

; Documentation
Source: "README.md"; DestDir: "{app}"; Flags: ignoreversion isreadme
Source: "INSTALL_GUIDE.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "CLEANUP_GUIDE.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "CLAUDE_DETECTION_FIX.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "AUTO_START_DOCKER_UPDATE.md"; DestDir: "{app}"; Flags: ignoreversion
Source: "VIRTUALIZATION_GUIDE.md"; DestDir: "{app}"; Flags: ignoreversion

[Dirs]
Name: "{app}\logs"; Permissions: users-modify

[Code]
var
  CredentialsPage: TInputQueryWizardPage;
  RSUsername: String;
  RSPassword: String;
  InstallDockerCheckbox: TNewCheckBox;
  InstallClaudeCheckbox: TNewCheckBox;

procedure InitializeWizard;
var
  DockerInstalled: Boolean;
  ClaudeInstalled: Boolean;
  PrereqPage: TWizardPage;
  Label1: TNewStaticText;
  Label2: TNewStaticText;
begin
  // Create prerequisites page
  PrereqPage := CreateCustomPage(wpWelcome, 'Prerequisites Check',
    'The installer will check and install required software');

  Label1 := TNewStaticText.Create(PrereqPage);
  Label1.Parent := PrereqPage.Surface;
  Label1.Caption := 'This installer requires the following software:' + #13#10#13#10 +
    '  • Docker Desktop (for running the MCP server)' + #13#10 +
    '  • Claude Desktop (for using the MCP server)' + #13#10#13#10 +
    'The installer will automatically check if these are installed.' + #13#10 +
    'If not, you can choose to install them automatically.';
  Label1.AutoSize := True;
  Label1.WordWrap := True;
  Label1.Width := PrereqPage.SurfaceWidth;

  // Create credentials page
  CredentialsPage := CreateInputQueryPage(PrereqPage.ID,
    'RS.ge Credentials', 'Enter your RS.ge API credentials',
    'Please enter your RS.ge Username (TIN) and Password. These will be used to connect to the RS.ge Waybill API.');

  CredentialsPage.Add('Username (TIN):', False);
  CredentialsPage.Add('Password:', True);

  // Set default values if available
  CredentialsPage.Values[0] := '';
  CredentialsPage.Values[1] := '';
end;

function NextButtonClick(CurPageID: Integer): Boolean;
begin
  Result := True;

  // Validate credentials page
  if CurPageID = CredentialsPage.ID then
  begin
    if (Trim(CredentialsPage.Values[0]) = '') or (Trim(CredentialsPage.Values[1]) = '') then
    begin
      MsgBox('Please enter both Username and Password.', mbError, MB_OK);
      Result := False;
    end
    else
    begin
      RSUsername := CredentialsPage.Values[0];
      RSPassword := CredentialsPage.Values[1];
    end;
  end;
end;

procedure CurStepChanged(CurStep: TSetupStep);
var
  ResultCode: Integer;
  EnvContent: AnsiString;
  EnvFile: String;
  PowerShellCmd: String;
begin
  if CurStep = ssPostInstall then
  begin
    // Create .env file with credentials
    EnvFile := ExpandConstant('{app}\.env');
    EnvContent := 'RS_SERVICE_USER=' + RSUsername + #13#10 +
                  'RS_SERVICE_PASSWORD=' + RSPassword + #13#10 +
                  'LOG_LEVEL=info' + #13#10;
    SaveStringToFile(EnvFile, EnvContent, False);

    // Run the installation script
    PowerShellCmd := 'powershell.exe -ExecutionPolicy Bypass -NoProfile -File "' +
                     ExpandConstant('{app}\install.ps1') + '"';

    if MsgBox('Do you want to run the automatic installation now?' + #13#10#13#10 +
              'This will:' + #13#10 +
              '  • Check and install Docker Desktop (if needed)' + #13#10 +
              '  • Check and install Claude Desktop (if needed)' + #13#10 +
              '  • Build and start the MCP server' + #13#10 +
              '  • Configure Claude Desktop' + #13#10#13#10 +
              'This may take 5-15 minutes depending on your system.' + #13#10#13#10 +
              'Click Yes to proceed or No to install manually later.',
              mbConfirmation, MB_YESNO) = IDYES then
    begin
      // Show message that installation is starting
      MsgBox('The installation will now begin.' + #13#10#13#10 +
             'A PowerShell window will open and show the progress.' + #13#10 +
             'Please do not close it until installation is complete.' + #13#10#13#10 +
             'Click OK to continue.', mbInformation, MB_OK);

      // Execute the installation script
      Exec('powershell.exe',
           '-ExecutionPolicy Bypass -NoProfile -NoExit -File "' +
           ExpandConstant('{app}\install.ps1') + '"',
           '', SW_SHOW, ewNoWait, ResultCode);
    end
    else
    begin
      MsgBox('Installation files have been copied to:' + #13#10 +
             ExpandConstant('{app}') + #13#10#13#10 +
             'To complete the installation manually, run:' + #13#10 +
             'powershell -ExecutionPolicy Bypass -File "' +
             ExpandConstant('{app}\install.ps1') + '"',
             mbInformation, MB_OK);
    end;
  end;
end;

[Icons]
Name: "{group}\Configure RS Waybill MCP"; Filename: "powershell.exe"; Parameters: "-ExecutionPolicy Bypass -File ""{app}\configure-claude.ps1"""; WorkingDir: "{app}"; IconFilename: "{sys}\shell32.dll"; IconIndex: 165
Name: "{group}\Cleanup Installation"; Filename: "powershell.exe"; Parameters: "-ExecutionPolicy Bypass -File ""{app}\cleanup.ps1"""; WorkingDir: "{app}"; IconFilename: "{sys}\shell32.dll"; IconIndex: 31
Name: "{group}\Installation Folder"; Filename: "{app}"; IconFilename: "{sys}\shell32.dll"; IconIndex: 3
Name: "{group}\Documentation"; Filename: "{app}\README.md"; IconFilename: "{sys}\shell32.dll"; IconIndex: 70
Name: "{group}\Uninstall {#MyAppName}"; Filename: "{uninstallexe}"; IconFilename: "{sys}\shell32.dll"; IconIndex: 31

[Run]
; Optionally open documentation after installation
Filename: "{app}\README.md"; Description: "View README"; Flags: postinstall shellexec skipifsilent unchecked

[UninstallRun]
; Run cleanup script before uninstalling
Filename: "powershell.exe"; Parameters: "-ExecutionPolicy Bypass -NoProfile -File ""{app}\cleanup.ps1"""; Flags: runhidden; RunOnceId: "cleanup"

[UninstallDelete]
Type: files; Name: "{app}\.env"
Type: files; Name: "{app}\logs\*"
Type: dirifempty; Name: "{app}\logs"
Type: dirifempty; Name: "{app}"

[Messages]
WelcomeLabel2=This will install [name/ver] on your computer.%n%nThis installer will automatically:%n  • Install Docker Desktop (if needed)%n  • Install Claude Desktop (if needed)%n  • Configure the RS.ge Waybill MCP Server%n  • Set up Claude Desktop integration%n%nIt is recommended that you close all other applications before continuing.
FinishedLabel=Installation files have been copied successfully!%n%nIf you chose to run the automatic installation, please wait for the PowerShell script to complete.%n%nAfter installation is complete:%n  1. Restart Claude Desktop%n  2. Test by asking: "Show me waybills from yesterday"

[Code]
// Function to check if Docker is installed
function IsDockerInstalled: Boolean;
var
  ResultCode: Integer;
begin
  Result := Exec('docker', '--version', '', SW_HIDE, ewWaitUntilTerminated, ResultCode) and (ResultCode = 0);
end;

// Function to check if Claude Desktop is installed
function IsClaudeInstalled: Boolean;
var
  ClaudePath1: String;
  ClaudePath2: String;
begin
  ClaudePath1 := ExpandConstant('{localappdata}\AnthropicClaude\');
  ClaudePath2 := ExpandConstant('{localappdata}\Programs\Claude\Claude.exe');
  Result := DirExists(ClaudePath1) or FileExists(ClaudePath2);
end;

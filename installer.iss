; ===================== EXTENSÃO DO NAVEGADOR (instalação automática, como o IDM) =====================
; Depois de publicar a extensão na Chrome Web Store (e, se quiser, no Microsoft Edge Add-ons), cole aqui os IDs
; (os 32 caracteres no fim da URL da extensão na loja). Escreva entre aspas.
;   ChromeExtId = ID na Chrome Web Store.
;   EdgeExtId   = ID no Microsoft Edge Add-ons (é DIFERENTE do ID do Chrome). Pode ficar vazio: nesse caso o Edge
;                 recebe a extensão da própria Chrome Web Store (o Edge aceita esse endereço de atualização).
; Os dois vazios = o instalador NÃO registra nada e usa só o passo a passo manual (Raio.exe --install-extension).
; Preenchido = o navegador instala a extensão sozinho na próxima abertura e mostra um aviso para o usuário
; clicar em "Ativar extensão" (o Chrome e o Edge exigem esse clique para extensões instaladas por programas).
#define ChromeExtId "pgepiikcbnmhiaakbokajoolfpbiceae"
#define EdgeExtId ""
#define ChromeUpdateUrl "https://clients2.google.com/service/update2/crx"
#define EdgeUpdateUrl "https://edge.microsoft.com/extensionwebstorebase/v1/crx"
#define FirefoxXpiUrl "https://addons.mozilla.org/firefox/downloads/latest/extensao@raio-gerenciador/latest.xpi"
#if ChromeExtId != "" || EdgeExtId != ""
  #define HasStore
#endif

[Setup]
AppName=Raio Gerenciador de Downloads
AppVersion=1.0
AppPublisher=Raio
DefaultDirName={autopf}\Raio
DefaultGroupName=Raio
OutputDir=installer
OutputBaseFilename=Raio-Setup
Compression=lzma
SolidCompression=yes
UninstallDisplayIcon={app}\Raio.exe
SetupIconFile=raio.ico
WizardImageFile=assets\instalador-grande.bmp
WizardSmallImageFile=assets\instalador-pequena.bmp
ArchitecturesInstallIn64BitMode=x64compatible

[Languages]
Name: "brazilianportuguese"; MessagesFile: "compiler:Languages\BrazilianPortuguese.isl"

[Tasks]
Name: "desktopicon"; Description: "Criar atalho na área de trabalho"
Name: "autostart"; Description: "Iniciar o Raio junto com o Windows"
Name: "torrentassoc"; Description: "Usar o Raio para abrir arquivos .torrent e links magnet"

[Files]
Source: "dist\Raio.exe"; DestDir: "{app}"; Flags: ignoreversion
; extensão do navegador (pasta "extension" ao lado deste arquivo, com o manifest.json dentro)
Source: "extension\*"; DestDir: "{app}\extension"; Flags: ignoreversion recursesubdirs createallsubdirs

[Icons]
Name: "{group}\Raio"; Filename: "{app}\Raio.exe"
Name: "{autodesktop}\Raio"; Filename: "{app}\Raio.exe"; Tasks: desktopicon

[Registry]
; "Iniciar com o Windows": é exatamente o valor que a caixa das Opções do Raio lê e grava (HKCU\...\Run, nome "Raio",
; abrindo direto na bandeja). Marcada por padrão; ao desmarcar em Opções o próprio Raio apaga este valor.
Root: HKCU; Subkey: "Software\Microsoft\Windows\CurrentVersion\Run"; ValueType: string; ValueName: "Raio"; ValueData: """{app}\Raio.exe"" --tray"; Tasks: autostart; Flags: uninsdeletevalue

#ifdef HasStore
[Registry]
; O Chrome e o Edge leem a chave da visão de 32 bits (Wow6432Node) e, em alguns casos, a de 64 bits: gravamos nas duas
; (HKLM32 = visão de 32 bits; HKLM64 = visão de 64 bits, só no Windows de 64 bits, por isso o Check: IsWin64).
; Ao desinstalar, as chaves somem (uninsdeletekey) e o navegador remove a extensão na próxima abertura.
#if ChromeExtId != ""
Root: HKLM32; Subkey: "Software\Google\Chrome\Extensions\{#ChromeExtId}"; ValueType: string; ValueName: "update_url"; ValueData: "{#ChromeUpdateUrl}"; Flags: uninsdeletekey
Root: HKLM64; Subkey: "Software\Google\Chrome\Extensions\{#ChromeExtId}"; ValueType: string; ValueName: "update_url"; ValueData: "{#ChromeUpdateUrl}"; Flags: uninsdeletekey; Check: IsWin64
#endif
#if EdgeExtId != ""
Root: HKLM32; Subkey: "Software\Microsoft\Edge\Extensions\{#EdgeExtId}"; ValueType: string; ValueName: "update_url"; ValueData: "{#EdgeUpdateUrl}"; Flags: uninsdeletekey
Root: HKLM64; Subkey: "Software\Microsoft\Edge\Extensions\{#EdgeExtId}"; ValueType: string; ValueName: "update_url"; ValueData: "{#EdgeUpdateUrl}"; Flags: uninsdeletekey; Check: IsWin64
#else
; sem ID próprio no Edge Add-ons: o Edge instala a extensão da Chrome Web Store
Root: HKLM32; Subkey: "Software\Microsoft\Edge\Extensions\{#ChromeExtId}"; ValueType: string; ValueName: "update_url"; ValueData: "{#ChromeUpdateUrl}"; Flags: uninsdeletekey
Root: HKLM64; Subkey: "Software\Microsoft\Edge\Extensions\{#ChromeExtId}"; ValueType: string; ValueName: "update_url"; ValueData: "{#ChromeUpdateUrl}"; Flags: uninsdeletekey; Check: IsWin64
#endif

[Messages]
brazilianportuguese.FinishedLabel=O [name] foi instalado.%n%nPara terminar a integração com o navegador: abra o Chrome ou o Edge e, quando aparecer o aviso "Extensão adicionada", clique em "Ativar extensão". Se o navegador já estava aberto, feche-o e abra de novo.%n%nNo Firefox, a extensão é adicionada na próxima abertura do navegador.
brazilianportuguese.FinishedLabelNoIcons=O [name] foi instalado.%n%nPara terminar a integração com o navegador: abra o Chrome ou o Edge e, quando aparecer o aviso "Extensão adicionada", clique em "Ativar extensão". Se o navegador já estava aberto, feche-o e abra de novo.%n%nNo Firefox, a extensão é adicionada na próxima abertura do navegador.
#endif

[Run]
; (os componentes de vídeo são baixados pelo [Code] abaixo, em CurStepChanged(ssPostInstall), com o andamento na própria tela)
; Chrome e Edge não deixam instaladores colocarem extensões sozinhos: este passo a passo leva o usuário até a pasta certa.
; Também como o usuário original (abrir o navegador como administrador não é desejável).
#ifndef HasStore
Filename: "{cmd}"; Parameters: "/c set PYINSTALLER_RESET_ENVIRONMENT=1&&start """" ""{app}\Raio.exe"" --install-extension"; Description: "Instalar a extensão no navegador (abre um passo a passo)"; Flags: runhidden runasoriginaluser nowait postinstall skipifsilent
#else
; com os IDs, o navegador já instala sozinho; o passo a passo fica como alternativa (outros navegadores, ou se o usuário ignorou o aviso)
Filename: "{cmd}"; Parameters: "/c set PYINSTALLER_RESET_ENVIRONMENT=1&&start """" ""{app}\Raio.exe"" --install-extension"; Description: "Ver o passo a passo da extensão (outros navegadores)"; Flags: runhidden runasoriginaluser nowait postinstall skipifsilent unchecked
#endif
Filename: "{cmd}"; Parameters: "/c set PYINSTALLER_RESET_ENVIRONMENT=1&&start """" ""{app}\Raio.exe"""; Description: "Abrir o Raio"; Flags: runhidden runasoriginaluser nowait postinstall skipifsilent

[Code]
// ===== Localiza o Firefox instalado =====
function FirefoxPath(Param: String): String;
var
  Key: String;
begin
  Key := 'Software\Microsoft\Windows\CurrentVersion\App Paths\firefox.exe';
  if not RegQueryStringValue(HKCU, Key, '', Result) then
    if not RegQueryStringValue(HKLM, Key, '', Result) then
      if not RegQueryStringValue(HKLM32, Key, '', Result) then
        Result := '';
  Result := RemoveQuotes(Result);
end;

function HasFirefox: Boolean;
begin
  Result := FileExists(FirefoxPath(''));
end;

// ===== Aviso ao instalar uma versão mais antiga por cima de uma mais nova =====
var
  FreshInstall: Boolean;    // o Raio não estava instalado quando o instalador abriu

function InitializeSetup: Boolean;
var
  Installed: String;
  OldV, NewV: Int64;
begin
  Result := True;
  FreshInstall := not RegKeyExists(HKA,
    'Software\Microsoft\Windows\CurrentVersion\Uninstall\Raio Gerenciador de Downloads_is1');
  // sem AppId no [Setup], a chave de desinstalação usa o AppName
  if not RegQueryStringValue(HKA, 'Software\Microsoft\Windows\CurrentVersion\Uninstall\Raio Gerenciador de Downloads_is1',
      'DisplayVersion', Installed) then
    Exit;
  if not StrToVersion(Installed, OldV) or not StrToVersion('{#SetupSetting("AppVersion")}', NewV) then
    Exit;
  if ComparePackedVersion(NewV, OldV) >= 0 then
    Exit;
  // "Não" é o padrão (e a resposta nas instalações silenciosas com as mensagens suprimidas)
  Result := SuppressibleMsgBox('Você já tem uma versão mais nova do Raio (' + Installed + ').' + #13#10 + #13#10 +
    'Deseja mesmo instalar a versão anterior ({#SetupSetting("AppVersion")})?',
    mbConfirmation, MB_YESNO or MB_DEFBUTTON2, IDNO) = IDYES;
end;

// ===== Componentes de vídeo: baixados com o andamento na própria tela de instalação =====
// O instalador inicia "Raio.exe --install-components" (como o usuário que abriu o instalador, sem janela) e fica num
// laço que (1) processa as mensagens da janela, para ela continuar respondendo (arrastar, minimizar), (2) lê
// "porcentagem|texto" do arquivo de progresso e atualiza a barra e o texto, e (3) regrava "<arquivo>.alive": se o
// instalador for fechado, o sinal para e o Raio interrompe o download. Ao terminar, o Raio grava "<arquivo>.done".
type
  TMsgRec = record
    hwnd: LongWord;
    message: LongWord;
    wParam: LongInt;
    lParam: LongInt;
    time: LongWord;
    ptX: LongInt;
    ptY: LongInt;
  end;

// Quando a atualização é iniciada pelo próprio Raio, o instalador herda dele as variáveis que apontam para a pasta
// temporária antiga, e o Raio.exe novo falha com "Failed to load Python DLL". Por isso todo Raio.exe aberto aqui
// recebe PYINSTALLER_RESET_ENVIRONMENT=1 (também vale para quem atualiza a partir da versão 1.1).
function RunRaioAsUser(Args: String; Wait: TExecWait; var ResultCode: Integer): Boolean;
begin
  Result := ExecAsOriginalUser(ExpandConstant('{cmd}'),
    '/c set PYINSTALLER_RESET_ENVIRONMENT=1&&"' + ExpandConstant('{app}\Raio.exe') + '" ' + Args,
    '', SW_HIDE, Wait, ResultCode);
end;

var
  CompFile, CompDir, CompLastText: String;
  CompLastPct: Integer;
  CompPage: TOutputMsgWizardPage;
  RejectButton: TNewButton;

// ===== Componentes obrigatórios: o usuário aceita ou a instalação é cancelada =====
procedure RejectClick(Sender: TObject);
begin
  // o Inno só aceita fechar com o botão Cancelar visível; ele mesmo pergunta se é para sair da instalação
  WizardForm.CancelButton.Visible := True;
  WizardForm.Close;
  WizardForm.CancelButton.Visible := False;
end;

procedure InitializeWizard;
begin
  CompPage := CreateOutputMsgPage(wpSelectTasks,
    'Componentes necessários', 'O Raio precisa deles para baixar vídeos e torrents',
    'Ao aceitar, o instalador:' + #13#10 + #13#10 +
    '- baixa da internet o yt-dlp, o Deno e o ffmpeg, para vídeos (cerca de 250 MB);' + #13#10 +
    '- baixa o aria2, para torrents e links magnet (cerca de 6 MB);' + #13#10 +
    '- libera o aria2 no firewall em redes privadas e bloqueia conexões de entrada em redes públicas;' + #13#10 +
    '- se você usa o Firefox, adiciona a extensão do Raio nele, que você pode remover quando quiser; se instalar o Raio de novo, ela volta (o Firefox passa a informar que é gerenciado por uma organização).' + #13#10 + #13#10 +
    'São programas gratuitos de terceiros, cada um com a própria licença. Se você rejeitar, o Raio não será instalado.');
  // o botão Rejeitar ocupa o lugar do Cancelar, só nesta tela
  RejectButton := TNewButton.Create(WizardForm);
  RejectButton.Parent := WizardForm.CancelButton.Parent;
  RejectButton.SetBounds(WizardForm.CancelButton.Left, WizardForm.CancelButton.Top,
    WizardForm.CancelButton.Width, WizardForm.CancelButton.Height);
  RejectButton.Anchors := WizardForm.CancelButton.Anchors;
  RejectButton.Caption := '&Rejeitar';
  RejectButton.OnClick := @RejectClick;
  RejectButton.Visible := False;
end;

procedure CurPageChanged(CurPageID: Integer);
begin
  RejectButton.Visible := CurPageID = CompPage.ID;
  WizardForm.CancelButton.Visible := not RejectButton.Visible and (CurPageID <> wpFinished);
  // nas outras telas o próprio Inno repõe o texto do botão (Avançar, Instalar, Concluir)
  if CurPageID = CompPage.ID then
    WizardForm.NextButton.Caption := '&Aceitar';
end;

function PeekMessage(var lpMsg: TMsgRec; hWnd: LongWord; wMsgFilterMin, wMsgFilterMax, wRemoveMsg: LongWord): LongInt;
external 'PeekMessageW@user32.dll stdcall';
function TranslateMessage(const lpMsg: TMsgRec): LongInt;
external 'TranslateMessage@user32.dll stdcall';
function DispatchMessage(const lpMsg: TMsgRec): LongInt;
external 'DispatchMessageW@user32.dll stdcall';

procedure PumpMessages;
var
  Msg: TMsgRec;
begin
  while PeekMessage(Msg, 0, 0, 0, 1) <> 0 do
  begin
    TranslateMessage(Msg);
    DispatchMessage(Msg);
  end;
end;

procedure ShowCompProgress;
var
  Raw: AnsiString;
  Txt: String;
  P, Pct, Span: Integer;
begin
  if FileExists(CompFile) and LoadStringFromFile(CompFile, Raw) then
  begin
    Txt := Trim(String(Raw));
    P := Pos('|', Txt);
    if P > 1 then
    begin
      Pct := StrToIntDef(Copy(Txt, 1, P - 1), -1);
      CompLastText := Copy(Txt, P + 1, Length(Txt));
      WizardForm.StatusLabel.Caption := CompLastText;
      if (Pct >= 0) and (Pct <= 100) then
      begin
        CompLastPct := Pct;
        Span := WizardForm.ProgressGauge.Max - WizardForm.ProgressGauge.Min;
        WizardForm.ProgressGauge.Position := WizardForm.ProgressGauge.Min + (Span div 100) * Pct;
      end;
    end;
  end;
end;

procedure InstallVideoComponents;
var
  ResultCode, Waited: Integer;
begin
  // Pasta de troca entre o instalador (administrador) e o Raio (usuário comum): liberada para os dois.
  CompDir := ExpandConstant('{commonappdata}\Raio\setup');
  CompFile := CompDir + '\componentes.txt';
  CompLastPct := -1;
  CompLastText := '';
  ForceDirectories(CompDir);
  Exec(ExpandConstant('{sys}\icacls.exe'), '"' + CompDir + '" /grant *S-1-5-32-545:(OI)(CI)M /Q', '',
    SW_HIDE, ewWaitUntilTerminated, ResultCode);
  DeleteFile(CompFile);
  DeleteFile(CompFile + '.done');
  SaveStringToFile(CompFile + '.alive', '1', False);
  WizardForm.StatusLabel.Caption := 'Baixando os componentes...';
  if not RunRaioAsUser('--install-components --components=video,torrent "--progress-file=' + CompFile + '"',
      ewNoWait, ResultCode) then
  begin
    MsgBox('Não foi possível iniciar o download dos componentes.' + #13#10 + #13#10 +
      'Depois da instalação, abra o Raio e use as Opções (abas Vídeo e Torrent).', mbInformation, MB_OK);
    Exit;
  end;
  Waited := 0;
  while not FileExists(CompFile + '.done') do
  begin
    PumpMessages;
    SaveStringToFile(CompFile + '.alive', '1', False);
    ShowCompProgress;
    Sleep(150);
    Waited := Waited + 1;
    if (Waited > 300) and (not FileExists(CompFile)) then
      Break;      // cerca de 45 s sem nenhum sinal do Raio: segue a instalação
    if Waited > 12000 then
      Break;      // limite de 30 minutos
  end;
  ShowCompProgress;
  DelTree(CompDir, True, True, True);
  if CompLastPct <> 100 then
    MsgBox('Os componentes não foram instalados agora.' + #13#10 + #13#10 +
      'Você pode instalá-los depois: abra o Raio e use as Opções (abas Vídeo e Torrent).' + #13#10 + #13#10 +
      'Detalhes no arquivo raio.log, na pasta .raio do seu usuário.', mbInformation, MB_OK);
end;

// ===== Firewall: cria as regras do aria2 antes da primeira execução, para o Windows não abrir o aviso =====
// Rede privada/domínio: aceita conexões de outros participantes do torrent. Rede pública: bloqueia as conexões de
// entrada, sem perguntar (o download continua funcionando pelas conexões que o próprio aria2 abre).
procedure Netsh(Params: String);
var
  ResultCode: Integer;
begin
  if not Exec(ExpandConstant('{sys}\netsh.exe'), 'advfirewall firewall ' + Params, '', SW_HIDE,
      ewWaitUntilTerminated, ResultCode) then
    Log('Firewall: não foi possível executar o netsh')
  else
    Log('Firewall: netsh ' + Params + ' -> ' + IntToStr(ResultCode));
end;

procedure AllowAria2InFirewall;
var
  Prog: String;
begin
  Prog := 'program="' + ExpandConstant('{%USERPROFILE}') + '\.raio\bin\aria2c.exe"';
  // tira regras anteriores deste programa (inclusive um bloqueio criado ao cancelar o aviso do Windows)
  Netsh('delete rule name=all ' + Prog);
  Netsh('add rule name="Raio (aria2)" dir=in action=allow enable=yes profile=private,domain ' + Prog);
  Netsh('add rule name="Raio (aria2)" dir=in action=block enable=yes profile=public ' + Prog);
end;

// ===== Raio como programa de .torrent e magnet (grava no registro do usuário que abriu o instalador) =====
procedure RegisterTorrent;
var
  ResultCode, Ignored: Integer;
begin
  if not RunRaioAsUser('--register-torrent', ewWaitUntilTerminated, ResultCode) then
    Exit;
  // 2 = outro programa já foi escolhido no Windows, e só o usuário pode trocar
  if (ResultCode = 2) and (not WizardSilent) then
  begin
    MsgBox('Outro programa já é o padrão para torrents neste computador, e o Windows só deixa você trocar.' + #13#10 + #13#10 +
      'Na tela que vai abrir, escolha o Raio para o tipo .torrent e para o protocolo MAGNET.',
      mbInformation, MB_OK);
    ShellExecAsOriginalUser('open', 'ms-settings:defaultapps', '', '', SW_SHOWNORMAL, ewNoWait, Ignored);
  end;
end;

// ===== Extensão no Firefox por política =====
// Extensions\Install instala a extensão e o usuário pode removê-la. O Firefox anota que a regra já rodou; numa
// instalação nova o próprio Raio apaga essa anotação (com o Firefox fechado), para a extensão voltar.
const
  FirefoxKey = 'SOFTWARE\Policies\Mozilla\Firefox';
  FirefoxListKey = 'SOFTWARE\Policies\Mozilla\Firefox\Extensions\Install';

// apaga a regra que impedia remover a extensão (usada em um instalador de teste)
procedure RemoveFirefoxLock;
var
  Current: String;
begin
  if RegQueryMultiStringValue(HKLM, FirefoxKey, 'ExtensionSettings', Current) and
      (Pos('{"extensao@raio-gerenciador":{', Current) = 1) then
    RegDeleteValue(HKLM, FirefoxKey, 'ExtensionSettings');
end;

procedure ForgetFirefoxInstall;
var
  ResultCode: Integer;
begin
  while RunRaioAsUser('--reset-firefox-extension', ewWaitUntilTerminated, ResultCode) and (ResultCode = 2) do
  begin
    if WizardSilent then
      Exit;
    if MsgBox('Feche o Firefox para que a extensão do Raio seja adicionada a ele.' + #13#10 + #13#10 +
        'Depois de fechar, clique em OK. Para pular essa etapa, clique em Cancelar.',
        mbInformation, MB_OKCANCEL) <> IDOK then
      Exit;
  end;
end;

procedure AddFirefoxExtension;
var
  I: Integer;
  Value: String;
begin
  RemoveFirefoxLock;
  if FreshInstall then
    ForgetFirefoxInstall;
  for I := 1 to 50 do
    if RegQueryStringValue(HKLM, FirefoxListKey, IntToStr(I), Value) and (Pos('{#FirefoxXpiUrl}', Value) = 1) then
    begin
      RegWriteStringValue(HKLM, FirefoxListKey, IntToStr(I), '{#FirefoxXpiUrl}');
      Exit;
    end;
  for I := 1 to 50 do
    if not RegValueExists(HKLM, FirefoxListKey, IntToStr(I)) then
    begin
      if not RegWriteStringValue(HKLM, FirefoxListKey, IntToStr(I), '{#FirefoxXpiUrl}') then
        Log('Firefox: não foi possível gravar a política da extensão');
      Exit;
    end;
end;

procedure RemoveFirefoxPolicy;
var
  I: Integer;
  Value: String;
begin
  RemoveFirefoxLock;
  for I := 1 to 50 do
    if RegQueryStringValue(HKLM, FirefoxListKey, IntToStr(I), Value) and (Pos('{#FirefoxXpiUrl}', Value) = 1) then
      RegDeleteValue(HKLM, FirefoxListKey, IntToStr(I));
  // apaga as chaves só se ficaram vazias (sem elas o Firefox deixa de mostrar o aviso de organização)
  RegDeleteKeyIfEmpty(HKLM, FirefoxListKey);
  RegDeleteKeyIfEmpty(HKLM, FirefoxKey + '\Extensions');
  RegDeleteKeyIfEmpty(HKLM, FirefoxKey);
  RegDeleteKeyIfEmpty(HKLM, 'SOFTWARE\Policies\Mozilla');
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssPostInstall then
  begin
    AllowAria2InFirewall;
    if HasFirefox then
      AddFirefoxExtension;
    if WizardIsTaskSelected('torrentassoc') then
      RegisterTorrent;
    if not WizardSilent then
      InstallVideoComponents;
  end;
end;

// Ao desinstalar: fecha o Raio (senão o Raio.exe fica em uso), apaga os componentes de vídeo baixados
// (yt-dlp, Deno, ffmpeg em %USERPROFILE%\.raio\bin) e remove o "iniciar com o Windows".
// A lista de downloads e as configurações (%USERPROFILE%\.raio) são mantidas.
// (.pydm é o nome antigo da pasta: o Raio a renomeia sozinho para .raio, mas limpamos as duas por garantia.)
procedure CurUninstallStepChanged(CurUninstallStep: TUninstallStep);
var
  ResultCode: Integer;
begin
  if CurUninstallStep = usUninstall then
  begin
    Exec(ExpandConstant('{sys}\taskkill.exe'), '/F /T /IM Raio.exe', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    Sleep(800);
    Exec(ExpandConstant('{app}\Raio.exe'), '--unregister-torrent', '', SW_HIDE, ewWaitUntilTerminated, ResultCode);
    Netsh('delete rule name="Raio (aria2)"');
    RemoveFirefoxPolicy;
    DelTree(ExpandConstant('{%USERPROFILE}') + '\.raio\bin', True, True, True);
    DelTree(ExpandConstant('{%USERPROFILE}') + '\.pydm\bin', True, True, True);   // nome antigo da pasta
    RegDeleteValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Run', 'Raio');
    RegDeleteValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Run', 'PyDM');   // nome usado antes da troca de nome
  end;
end;

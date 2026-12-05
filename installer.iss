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
Name: "videocomponents"; Description: "Baixar os componentes para baixar vídeos de sites (yt-dlp, Deno e ffmpeg - cerca de 250 MB, precisa de internet)"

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
brazilianportuguese.FinishedLabel=O [name] foi instalado.%n%nPara terminar a integração com o navegador: abra o Chrome ou o Edge e, quando aparecer o aviso "Extensão adicionada", clique em "Ativar extensão". Se o navegador já estava aberto, feche-o e abra de novo.
brazilianportuguese.FinishedLabelNoIcons=O [name] foi instalado.%n%nPara terminar a integração com o navegador: abra o Chrome ou o Edge e, quando aparecer o aviso "Extensão adicionada", clique em "Ativar extensão". Se o navegador já estava aberto, feche-o e abra de novo.
#endif

[Run]
; roda como o usuário que abriu o instalador (e não como o administrador): os componentes vão para a pasta .raio dele
; O Raio baixa sem janela e grava o andamento num arquivo; o [Code] abaixo mostra na própria tela de instalação.
Filename: "{app}\Raio.exe"; Parameters: "--install-components ""--progress-file={tmp}\raio-componentes.txt"""; StatusMsg: "Baixando os componentes de vídeo..."; Tasks: videocomponents; Flags: runasoriginaluser skipifsilent
; Chrome e Edge não deixam instaladores colocarem extensões sozinhos: este passo a passo leva o usuário até a pasta certa.
; Também como o usuário original (abrir o navegador como administrador não é desejável).
#ifndef HasStore
Filename: "{app}\Raio.exe"; Parameters: "--install-extension"; Description: "Instalar a extensão no navegador (abre um passo a passo)"; Flags: runasoriginaluser nowait postinstall skipifsilent
#else
; com os IDs, o navegador já instala sozinho; o passo a passo fica como alternativa (outros navegadores, ou se o usuário ignorou o aviso)
Filename: "{app}\Raio.exe"; Parameters: "--install-extension"; Description: "Ver o passo a passo da extensão (outros navegadores)"; Flags: runasoriginaluser nowait postinstall skipifsilent unchecked
#endif
Filename: "{app}\Raio.exe"; Description: "Abrir o Raio"; Flags: nowait postinstall skipifsilent

[Code]
// ===== Componentes de vídeo: andamento mostrado na própria tela de instalação =====
// O Raio.exe (--install-components --progress-file=...) baixa sem janela e grava "porcentagem|texto" no arquivo abaixo.
// Um temporizador do Windows (SetTimer + CreateCallback, como no exemplo da documentação do Inno Setup) lê o arquivo
// e atualiza a barra e o texto do instalador. Ele também regrava "<arquivo>.alive": se o instalador for
// cancelado/fechado, o sinal para e o Raio interrompe o download.
var
  CompFile: String;
  CompActive: Boolean;

function SetTimer(hWnd: HWND; nIDEvent: UINT_PTR; uElapse: UINT; lpTimerFunc: NativeInt): UINT_PTR;
external 'SetTimer@user32.dll stdcall';

procedure CompTimerProc(Arg1: HWND; Arg2: UINT; Arg3: UINT_PTR; Arg4: DWORD);
var
  Raw: AnsiString;
  Txt: String;
  P, Pct, Span: Integer;
begin
  if not CompActive then
    Exit;
  SaveStringToFile(CompFile + '.alive', '1', False);
  if FileExists(CompFile) and LoadStringFromFile(CompFile, Raw) then
  begin
    Txt := Trim(String(Raw));
    P := Pos('|', Txt);
    if P > 1 then
    begin
      Pct := StrToIntDef(Copy(Txt, 1, P - 1), -1);
      WizardForm.StatusLabel.Caption := Copy(Txt, P + 1, Length(Txt));
      if (Pct >= 0) and (Pct <= 100) then
      begin
        Span := WizardForm.ProgressGauge.Max - WizardForm.ProgressGauge.Min;
        WizardForm.ProgressGauge.Position := WizardForm.ProgressGauge.Min + (Span div 100) * Pct;
      end;
    end;
  end;
end;

procedure InitializeWizard;
begin
  CompFile := ExpandConstant('{tmp}\raio-componentes.txt');
  CompActive := False;
  SetTimer(0, 0, 400, CreateCallback(@CompTimerProc));
end;

procedure CurStepChanged(CurStep: TSetupStep);
begin
  if CurStep = ssInstall then
  begin
    DeleteFile(CompFile);
    DeleteFile(CompFile + '.alive');
    CompActive := WizardIsTaskSelected('videocomponents');
  end
  else if CurStep = ssDone then
    CompActive := False;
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
    DelTree(ExpandConstant('{%USERPROFILE}') + '\.raio\bin', True, True, True);
    DelTree(ExpandConstant('{%USERPROFILE}') + '\.pydm\bin', True, True, True);   // nome antigo da pasta
    RegDeleteValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Run', 'Raio');
    RegDeleteValue(HKCU, 'Software\Microsoft\Windows\CurrentVersion\Run', 'PyDM');   // nome usado antes da troca de nome
  end;
end;

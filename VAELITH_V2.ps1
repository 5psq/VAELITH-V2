# ============================================================
#   VAELITH V2 - Sistema de Deteccao de Arquivos Suspeitos
#   Autor: VAELITH Security Tools
# ============================================================

$Host.UI.RawUI.BackgroundColor = "Black"
$Host.UI.RawUI.ForegroundColor = "Cyan"
Clear-Host

# ─────────────────────────────────────────────
#  FUNCOES AUXILIARES
# ─────────────────────────────────────────────

function Write-Banner {
    $banner = @"

  ██╗   ██╗ █████╗ ███████╗██╗     ██╗████████╗██╗  ██╗
  ██║   ██║██╔══██╗██╔════╝██║     ██║╚══██╔══╝██║  ██║
  ██║   ██║███████║█████╗  ██║     ██║   ██║   ███████║
  ╚██╗ ██╔╝██╔══██║██╔══╝  ██║     ██║   ██║   ██╔══██║
   ╚████╔╝ ██║  ██║███████╗███████╗██║   ██║   ██║  ██║
    ╚═══╝  ╚═╝  ╚═╝╚══════╝╚══════╝╚═╝   ╚═╝   ╚═╝  ╚═╝
                          V  2
"@
    Write-Host $banner -ForegroundColor Cyan
}

function Write-Section {
    param([string]$Title)
    Write-Host ""
    Write-Host ("+" + ("─" * 62) + "+") -ForegroundColor DarkCyan
    Write-Host "|  $Title" -ForegroundColor Yellow
    Write-Host ("+" + ("─" * 62) + "+") -ForegroundColor DarkCyan
}

function Write-SubLine {
    param([string]$Label, [string]$Value, [string]$Color = "Green")
    Write-Host ("  {0,-25}: " -f $Label) -NoNewline -ForegroundColor Gray
    Write-Host $Value -ForegroundColor $Color
}

function Write-Separator {
    Write-Host ("  " + ("-" * 60)) -ForegroundColor DarkGray
}

function Get-Timestamp {
    return (Get-Date).ToString("HH:mm:ss")
}

# ─────────────────────────────────────────────
#  INICIO
# ─────────────────────────────────────────────

Clear-Host
Write-Banner

$totalEtapas = 7
$etapaAtual  = 1

Write-Host ""
Write-Host ("  [ ETAPA $etapaAtual de $totalEtapas ]") -NoNewline -ForegroundColor DarkCyan
Write-Host ("                           + " + (Get-Timestamp)) -ForegroundColor Green
Write-Host ("  " + ("=" * 60)) -ForegroundColor DarkCyan
Write-Host "  Verificacao do Sistema" -ForegroundColor Yellow
Write-Host ("  " + ("=" * 60)) -ForegroundColor DarkCyan

# ─────────────────────────────────────────────
#  ETAPA 1 - INFO DO SISTEMA
# ─────────────────────────────────────────────

Write-Section "INFORMACOES DO SISTEMA"

$os      = (Get-CimInstance Win32_OperatingSystem)
$cpu     = (Get-CimInstance Win32_Processor).Name
$ram     = [math]::Round($os.TotalVisibleMemorySize / 1MB, 1)
$usuario = $env:USERNAME
$host_   = $env:COMPUTERNAME

Write-SubLine "Hostname"    $host_
Write-SubLine "Usuario"     $usuario
Write-SubLine "SO"          $os.Caption
Write-SubLine "Arquitetura" $os.OSArchitecture
Write-SubLine "CPU"         $cpu
Write-SubLine "RAM (GB)"    "$ram GB"
Write-Host ""

# ─────────────────────────────────────────────
#  ETAPA 2 - EXTENSOES PERIGOSAS
# ─────────────────────────────────────────────

$etapaAtual = 2
Write-Host ""
Write-Host ("  [ ETAPA $etapaAtual de $totalEtapas ]") -NoNewline -ForegroundColor DarkCyan
Write-Host ("                           + " + (Get-Timestamp)) -ForegroundColor Green
Write-Host ("  " + ("=" * 60)) -ForegroundColor DarkCyan
Write-Host "  Buscando Arquivos com Extensoes Perigosas" -ForegroundColor Yellow
Write-Host ("  " + ("=" * 60)) -ForegroundColor DarkCyan

$extensoesSuspeitas = @("*.exe","*.bat","*.cmd","*.ps1","*.vbs","*.js","*.jar","*.hta","*.scr","*.pif","*.com","*.msi","*.dll")
$caminhosVerificar  = @(
    "$env:TEMP",
    "$env:APPDATA",
    "$env:LOCALAPPDATA\Temp",
    "$env:PUBLIC",
    "$env:USERPROFILE\Downloads"
)

$arquivosSuspeitos = @()

foreach ($caminho in $caminhosVerificar) {
    if (Test-Path $caminho) {
        foreach ($ext in $extensoesSuspeitas) {
            $encontrados = Get-ChildItem -Path $caminho -Filter $ext -Recurse -Force -ErrorAction SilentlyContinue
            $arquivosSuspeitos += $encontrados
        }
    }
}

Write-Section "ARQUIVOS SUSPEITOS ENCONTRADOS"

if ($arquivosSuspeitos.Count -eq 0) {
    Write-Host "  Nenhum arquivo suspeito encontrado." -ForegroundColor Green
} else {
    Write-Host ("  Total encontrado: " + $arquivosSuspeitos.Count) -ForegroundColor Red
    Write-Host ""
    foreach ($arq in $arquivosSuspeitos | Sort-Object LastWriteTime -Descending | Select-Object -First 30) {
        $tamanho = [math]::Round($arq.Length / 1KB, 1)
        Write-Host ("  [!] ") -NoNewline -ForegroundColor Red
        Write-Host ("{0,-45}" -f $arq.FullName) -NoNewline -ForegroundColor White
        Write-Host (" {0,8} KB" -f $tamanho) -ForegroundColor DarkYellow
    }
}

# ─────────────────────────────────────────────
#  ETAPA 3 - ARQUIVOS OCULTOS SUSPEITOS
# ─────────────────────────────────────────────

$etapaAtual = 3
Write-Host ""
Write-Host ("  [ ETAPA $etapaAtual de $totalEtapas ]") -NoNewline -ForegroundColor DarkCyan
Write-Host ("                           + " + (Get-Timestamp)) -ForegroundColor Green
Write-Host ("  " + ("=" * 60)) -ForegroundColor DarkCyan
Write-Host "  Arquivos Ocultos em Diretorios Suspeitos" -ForegroundColor Yellow
Write-Host ("  " + ("=" * 60)) -ForegroundColor DarkCyan

$ocultos = @()
foreach ($caminho in $caminhosVerificar) {
    if (Test-Path $caminho) {
        $ocultos += Get-ChildItem -Path $caminho -Force -Recurse -ErrorAction SilentlyContinue |
            Where-Object { $_.Attributes -match "Hidden" }
    }
}

Write-Section "ARQUIVOS OCULTOS"

if ($ocultos.Count -eq 0) {
    Write-Host "  Nenhum arquivo oculto encontrado nos diretorios verificados." -ForegroundColor Green
} else {
    Write-Host ("  Total: " + $ocultos.Count) -ForegroundColor Yellow
    foreach ($oc in $ocultos | Select-Object -First 20) {
        Write-Host "  [~] " -NoNewline -ForegroundColor DarkYellow
        Write-Host $oc.FullName -ForegroundColor White
    }
}

# ─────────────────────────────────────────────
#  ETAPA 4 - PROCESSOS EM EXECUCAO
# ─────────────────────────────────────────────

$etapaAtual = 4
Write-Host ""
Write-Host ("  [ ETAPA $etapaAtual de $totalEtapas ]") -NoNewline -ForegroundColor DarkCyan
Write-Host ("                           + " + (Get-Timestamp)) -ForegroundColor Green
Write-Host ("  " + ("=" * 60)) -ForegroundColor DarkCyan
Write-Host "  Processos em Execucao" -ForegroundColor Yellow
Write-Host ("  " + ("=" * 60)) -ForegroundColor DarkCyan

Write-Section "APLICATIVOS ABERTOS"

$processos = Get-Process | Sort-Object Name | Select-Object -Property Name, Id, CPU, WorkingSet

foreach ($proc in $processos) {
    $mem = [math]::Round($proc.WorkingSet / 1MB, 1)
    Write-Host ("  {0,-30} [{1}]   {2} MB" -f $proc.Name, $proc.Id, $mem) -ForegroundColor Cyan
}

# ─────────────────────────────────────────────
#  ETAPA 5 - ANTIVIRUS / DEFENDER
# ─────────────────────────────────────────────

$etapaAtual = 5
Write-Host ""
Write-Host ("  [ ETAPA $etapaAtual de $totalEtapas ]") -NoNewline -ForegroundColor DarkCyan
Write-Host ("                           + " + (Get-Timestamp)) -ForegroundColor Green
Write-Host ("  " + ("=" * 60)) -ForegroundColor DarkCyan
Write-Host "  Status de Seguranca" -ForegroundColor Yellow
Write-Host ("  " + ("=" * 60)) -ForegroundColor DarkCyan

Write-Section "ANTIVIRUS / DEFENDER"

try {
    $def = Get-MpComputerStatus -ErrorAction Stop
    $avStatus  = if ($def.AntivirusEnabled)      { "ON" } else { "OFF" }
    $rtStatus  = if ($def.RealTimeProtectionEnabled) { "ON" } else { "OFF" }
    $tpStatus  = if ($def.IsTamperProtected)     { "ON" } else { "OFF" }

    $avColor = if ($avStatus -eq "ON") { "Green" } else { "Red" }
    $rtColor = if ($rtStatus -eq "ON") { "Green" } else { "Red" }
    $tpColor = if ($tpStatus -eq "ON") { "Green" } else { "Red" }

    Write-SubLine "Antivirus"    $avStatus $avColor
    Write-SubLine "Tempo Real"   $rtStatus $rtColor
    Write-SubLine "Tamper Prot"  $tpStatus $tpColor
} catch {
    Write-Host "  Nao foi possivel obter status do Defender." -ForegroundColor DarkYellow
}

# ─────────────────────────────────────────────
#  ETAPA 6 - FIREWALL
# ─────────────────────────────────────────────

$etapaAtual = 6
Write-Section "FIREWALL"

try {
    $fw = Get-NetFirewallProfile -ErrorAction Stop
    foreach ($perfil in $fw) {
        $status = if ($perfil.Enabled) { "ON" } else { "OFF" }
        $cor    = if ($perfil.Enabled) { "Green" } else { "Red" }
        Write-SubLine $perfil.Name $status $cor
    }
} catch {
    Write-Host "  Nao foi possivel verificar o Firewall." -ForegroundColor DarkYellow
}

# ─────────────────────────────────────────────
#  ETAPA 7 - ISOLAMENTO DE NUCLEO
# ─────────────────────────────────────────────

$etapaAtual = 7
Write-Host ""
Write-Host ("  [ ETAPA $etapaAtual de $totalEtapas ]") -NoNewline -ForegroundColor DarkCyan
Write-Host ("                           + " + (Get-Timestamp)) -ForegroundColor Green
Write-Host ("  " + ("=" * 60)) -ForegroundColor DarkCyan
Write-Host "  Protecoes Avancadas" -ForegroundColor Yellow
Write-Host ("  " + ("=" * 60)) -ForegroundColor DarkCyan

Write-Section "ISOLAMENTO DE NUCLEO (VBS/HVCI)"

try {
    $hvci = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard\Scenarios\HypervisorEnforcedCodeIntegrity" -ErrorAction Stop).Enabled
    $hvciStatus = if ($hvci -eq 1) { "Ativado" } else { "Desativado" }
    $hvciCor    = if ($hvci -eq 1) { "Green" }   else { "Red" }
    Write-SubLine "HVCI" $hvciStatus $hvciCor
} catch {
    Write-Host "  HVCI : " -NoNewline -ForegroundColor Gray
    Write-Host "Desativado" -ForegroundColor Red
}

try {
    $vbs = (Get-ItemProperty "HKLM:\SYSTEM\CurrentControlSet\Control\DeviceGuard" -ErrorAction Stop).EnableVirtualizationBasedSecurity
    $vbsStatus = if ($vbs -eq 1) { "Ativado" } else { "Desativado" }
    $vbsCor    = if ($vbs -eq 1) { "Green" }  else { "Red" }
    Write-SubLine "VBS" $vbsStatus $vbsCor
} catch {
    Write-Host "  VBS  : " -NoNewline -ForegroundColor Gray
    Write-Host "Desativado" -ForegroundColor Red
}

# ─────────────────────────────────────────────
#  RODAPE
# ─────────────────────────────────────────────

Write-Host ""
Write-Host ("  " + ("=" * 60)) -ForegroundColor DarkCyan
Write-Host "  VAELITH V2 - Scan concluido em: " -NoNewline -ForegroundColor DarkGray
Write-Host (Get-Timestamp) -ForegroundColor Cyan
Write-Host ("  " + ("=" * 60)) -ForegroundColor DarkCyan
Write-Host ""

Read-Host "  Pressione ENTER para sair"


# Automated Wazuh Endpoint Lifecycle Management
# Version: 1.0
# Execution context: Administrator / Local SYSTEM

$ErrorActionPreference = "Stop"

# Deployment configuration
$Manager = "172.28.50.10"
$Organization = "LAB"
$Source = "\\DC01.yourcorp.com\WazuhDeploy\wazuh-agent.msi"

$WorkDir = "C:\ProgramData\WazuhDeployment"
$LogFile = "$WorkDir\deployment.log"
$LocalMSI = "$WorkDir\wazuh-agent.msi"
$IdentityFile = "$WorkDir\identity.txt"
$AgentDir = "${env:ProgramFiles(x86)}\ossec-agent"

New-Item -Path $WorkDir -ItemType Directory -Force | Out-Null

function Write-Log {
    param([string]$Message)

    $Entry = "$(Get-Date -Format 'yyyy-MM-dd HH:mm:ss') | $Message"
    Add-Content -Path $LogFile -Value $Entry
    Write-Host $Entry
}

try {
    Write-Log "Starting deployment check."

    # Preserve existing installations and enrollment credentials
    $Service = Get-Service -Name WazuhSvc -ErrorAction SilentlyContinue

    if ($Service) {
        Set-Service -Name WazuhSvc -StartupType Automatic

        if ($Service.Status -ne "Running") {
            Start-Service -Name WazuhSvc
        }

        Write-Log "Existing agent detected. Enrollment preserved."

        if (Test-Path "$AgentDir\client.keys") {
            if ((Get-Item "$AgentDir\client.keys").Length -gt 0) {
                Write-Log "Enrollment credentials present."
                exit 0
            }
        }

        Write-Log "WARNING: Agent installed but enrollment not confirmed."
        exit 1
    }

    # Retrieve and validate hardware UUID
    $RawUUID = (Get-CimInstance Win32_ComputerSystemProduct).UUID
    $UUID = [guid]::Parse($RawUUID).ToString("D").ToUpperInvariant()

    if ($UUID -in @(
        "00000000-0000-0000-0000-000000000000",
        "FFFFFFFF-FFFF-FFFF-FFFF-FFFFFFFFFFFF"
    )) {
        throw "Invalid SMBIOS UUID."
    }

    # Generate a deterministic hardware fingerprint
    $SHA256 = [System.Security.Cryptography.SHA256]::Create()

    try {
        $Bytes = [System.Text.Encoding]::UTF8.GetBytes($UUID)
        $Hash = $SHA256.ComputeHash($Bytes)
        $Fingerprint = [BitConverter]::ToString($Hash).Replace("-", "").Substring(0,12)
    }
    finally {
        $SHA256.Dispose()
    }

    # Preserve deployment identity across installation retries
    if (Test-Path $IdentityFile) {
        $AgentName = (Get-Content $IdentityFile -Raw).Trim()
    }
    else {
        $DeploymentID = [guid]::NewGuid().ToString("N").Substring(0,8).ToUpperInvariant()

        $AgentName = "$Organization-$env:COMPUTERNAME-$Fingerprint-$DeploymentID"

        Set-Content -Path $IdentityFile -Value $AgentName
    }

    Write-Log "Hardware fingerprint: $Fingerprint"
    Write-Log "Agent identity: $AgentName"

    # Wait for network and deployment share
    $Ready = $false

    for ($Attempt = 1; $Attempt -le 12; $Attempt++) {
        if (Test-Path $Source) {
            $Ready = $true
            break
        }

        Write-Log "Waiting for deployment share ($Attempt/12)."
        Start-Sleep -Seconds 10
    }

    if (-not $Ready) {
        throw "Deployment share unavailable."
    }

    # Stage installer locally
    Copy-Item -Path $Source -Destination $LocalMSI -Force

    # Verify installer signature
    $Signature = Get-AuthenticodeSignature -FilePath $LocalMSI

    if ($Signature.Status -ne "Valid") {
        throw "Installer signature validation failed: $($Signature.Status)"
    }

    Write-Log "Installer signature validated."

    # Silent installation and automatic enrollment
    $Arguments = @(
        "/i"
        "`"$LocalMSI`""
        "/qn"
        "/norestart"
        "WAZUH_MANAGER=$Manager"
        "WAZUH_REGISTRATION_SERVER=$Manager"
        "WAZUH_AGENT_NAME=$AgentName"
        "/L*v"
        "`"$WorkDir\installer.log`""
    )

    $Process = Start-Process `
        -FilePath "msiexec.exe" `
        -ArgumentList $Arguments `
        -Wait `
        -PassThru

    if ($Process.ExitCode -notin @(0, 3010)) {
        throw "MSI installation failed: $($Process.ExitCode)"
    }

    Write-Log "Installation completed. MSI exit code: $($Process.ExitCode)"

    Set-Service -Name WazuhSvc -StartupType Automatic
    Start-Service -Name WazuhSvc

    # Wait for enrollment credentials
    for ($Attempt = 1; $Attempt -le 12; $Attempt++) {
        if (Test-Path "$AgentDir\client.keys") {
            if ((Get-Item "$AgentDir\client.keys").Length -gt 0) {
                Write-Log "Enrollment credentials received."
                Remove-Item $LocalMSI -Force
                Write-Log "Deployment completed. Verify Active status on manager."
                exit 0
            }
        }

        Start-Sleep -Seconds 5
    }

    Write-Log "WARNING: Agent installed but enrollment not yet confirmed."
    exit 1
}
catch {
    Write-Log "ERROR: $($_.Exception.Message)"
    exit 1
}

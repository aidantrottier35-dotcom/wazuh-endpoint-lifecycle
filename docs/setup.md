# Setup

This is how I set up this project, the OS, and machines that I used. 

## 1. Lab environment

- Windows Server 2025: DC01, 172.28.50.20
- Ubuntu Server 26.04: Wazuh, 172.28.50.10
	- 64 GB disk - any smaller and Wazuhs dashboard will fail to install.
	- 4 GB RAM with 4 GB swap - This is a small lab, and this ram size is not recommended. 
- Domain: yourcorp.com 
- Hyper-V internal network: 172.28.50.0/24
	- Remember to segment your network in Hyper-V to avoid having a rouge domain controller.
- Wazuh version: 4.14.11

Change the addresses, domain and script settings to match your environment, and in this lab I used DC01 as the test endpoint. 
## 2. Install Wazuh



```bash
sudo apt update
sudo apt install -y curl
curl -fLO https://packages.wazuh.com/4.14/wazuh-install.sh
sudo bash wazuh-install.sh -a -i
```

The `-i` flag bypasses installer checks, and review the warnings before using it. Open https://172.28.50.10 and log in using the generated credentials. The lab uses passwordless enrollment for the agents. 

## 3. Create the file share

Run PowerShell as administrator on DC01:

```powershell
New-Item -Path 'C:\Deployment\Wazuh' -ItemType Directory -Force
Invoke-WebRequest -Uri 'https://packages.wazuh.com/4.x/windows/wazuh-agent-4.14.11-1.msi' -OutFile 'C:\Deployment\Wazuh\wazuh-agent.msi'
```

Copy `Deploy-Wazuh.ps1` into the same folder and update its settings if needed.

```powershell
icacls 'C:\Deployment\Wazuh' /inheritance:r /grant:r 'SYSTEM:(OI)(CI)F' 'LAB\Domain Admins:(OI)(CI)F' 'LAB\Domain Computers:(OI)(CI)RX' 'LAB\Domain Controllers:(OI)(CI)RX'
New-SmbShare -Name 'WazuhDeploy' -Path 'C:\Deployment\Wazuh' -ReadAccess 'LAB\Domain Computers','LAB\Domain Controllers' -FullAccess 'LAB\Domain Admins'
```

Only administrators and the system should have write access to this file to prevent malicious modifications to the file. 

## 4. Configure Group Policy

1. Open Group Policy Management (`gpmc.msc`).
2. Create a new GPO named `Wazuh - Automated Endpoint Deployment` and link it to the target computer OU. For this lab, use the Domain Controllers OU and restrict security filtering to DC01. 
3. Go to Computer Configuration > Policies > Windows Settings > Scripts (Startup/Shutdown) > Startup.
4. Under Scripts, click Add and enter `powershell.exe` as the script name.
5. Enter the following script parameters. This will use the script that you have copied in. 

```text
-NoProfile -NonInteractive -ExecutionPolicy Bypass -File "\\DC01.yourcorp.com\WazuhDeploy\Deploy-Wazuh.ps1"
```

6. Apply the policy, and check to see if Wazuh agent is running. 

```powershell
gpupdate /force
Get-Service WazuhSvc
```

7. Then restart the target computer. The script runs as the system, copies the MSI locally and installs the agent with no user login is required.

## 5. Verify

Check the Wazuh dashboard for an active agent. Follow [testing.md](testing.md) for more checks. For production, use authenticated enrollment, signed scripts and administrator-only write permissions on the local staging folder. Do not publish credentials or agent keys. [Official Wazuh installation guide](https://documentation.wazuh.com/current/installation-guide/index.html)

# Testing

The initial deployment was successful using DC01 as the test endpoint, and the following steps can be used to repeat and verify the deployment. 

## 1. Check connectivity and Group Policy

Run PowerShell as administrator on the target computer to check that the Wazuh manager is reachable, the share is accessible, and the deployment GPO is listed. 

```powershell
Test-Path '\\DC01.yourcorp.com\WazuhDeploy\Deploy-Wazuh.ps1'
Test-NetConnection 172.28.50.10 -Port 1514
Test-NetConnection 172.28.50.10 -Port 1515
gpresult /r /scope computer
```

## 2. Test automatic installation

On a computer without an existing agent, add it to the domain, apply the policy and then restart the computer.

```powershell
gpupdate /force
Restart-Computer
```

After restarting, check the service and deployment log:

```powershell
Get-Service WazuhSvc
Get-Content 'C:\ProgramData\WazuhDeployment\deployment.log'
```

You should see the Wazuh service is running and the log shows the generated hardware fingerprint, agent name and successful installation. Then, open the Wazuh dashboard VIA the web portal and confirm the endpoint is Active. 
## 3. Troubleshooting


| Problem                                  | Checks                                                                                                                |
| ---------------------------------------- | --------------------------------------------------------------------------------------------------------------------- |
| No deployment log                        | check GPO scope, script path and computer account share permissions.                                                  |
| Installation fails                       | check `C:\ProgramData\WazuhDeployment\installer.log`                                                                  |
| Agent is inactive                        | check ports 1514 and 1515 and the Wazuh manager.                                                                      |
| Dashboard installation runs out of space | check host and guest storage. Expanding the lab disk from 32 GB to 64 GB and growing LVM and ext4 resolved this issue |


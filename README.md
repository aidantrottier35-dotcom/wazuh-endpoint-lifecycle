# Automated Wazuh Endpoint Lifecycle Management

<img src="images/Pasted%20image%2020261210163254.png" alt="Wazuh Agent Dashboard" width="100%">

## Summary

This project automates the installation and enrollment of Wazuh agents on Windows computers using PowerShell and Active Directory Group Policy. The project addresses the challenge of maintaining consistent security monitoring when computers are newly provisioned, replaced or reimaged.

## What it does

- Automatically installs and configures Wazuh agents at computer startup.
- Deploys the script through a network file share the domain controllers.
- Hardware-based identification using the SMBIOS UUID.
- Unique agent names for each deployment to avoid duplication
## Requirements

- Windows Server with Active Directory and Group Policy.
- Ubuntu server running Wazuh.
- Wazuh Windows agent MSI installer.
- Network connectivity between devices.

## Getting Started

1. Install and configure the Wazuh server running on your choice of Linux.
2. Create a network share containing the PowerShell script and MSI installer for Wazuh.
3. Adjust the configuration variables in [Deploy-Wazuh.ps1](Deploy-Wazuh.ps1) to match your environment. IE: $Manager for the Wazuh manager IP, and $Organization for the prefix name.
4. Configure a Group Policy computer startup script.
5. Restart the target computer and verify enrollment in the Wazuh dashboard.
## Documentation

- [Setup Guide](docs/setup.md)
- [Testing Guide](docs/testing.md)
## Project Status

Automated deployment was successfully demonstrated in a Hyper-V lab using a Windows domain controller and an Ubuntu Wazuh server. Future improvements include historical hardware tracking, automated cleanup of inactive agents and further testing across reimaged workstations.

## AI Disclosure 

ChatGPT was used in creating the `Deploy-Wazuh.ps1` script, installation PowerShell commands, and review of the documentation.  


<div align="center">

# CrunchCo Control Tower

**An intelligent supply chain visibility and analytics solution powered by InterSystems Supply Chain Orchestrator and InterSystems IRIS.**

**CrunchCo Control Tower provides a centralized view of supply chain operations, helping users monitor inventory, track supplier performance, identify operational issues, and gain insights through dashboards and KPIs.**

**The solution combines InterSystems Supply Chain Orchestrator (SCO), InterSystems IRIS, ObjectScript, REST APIs, and a web-based dashboard into one deployable application.**

*Built for the InterSystems SCO Holiday Rush Programming Challenge.*

</div>

---


## Documentation

- [Quick Start](#quick-start)
- [Technology Bonus Table](#technology-bonus-table)
- [Project Overview](#1-project-overview)
- [Technology Stack](#2-technology-stack)
- [Architecture](#3-architecture)
- [Project Structure](#4-project-structure)
- [Prerequisites](#5-prerequisites)
- [Default Credentials](#7-default-credentials)
- [What the Setup Script Does](#8-run-the-application)
- [Access the Application](#9-access-the-application)
- [Docker Commands](#10-verify-docker-services)
- [Data Initialization](#11-data-initialization)
- [Persistent Storage](#12-persistent-storage)
- [Troubleshooting](#13-troubleshooting)
- [Third-Party Components and Licensing](#15-third-party-components-and-licensing)

---

## Quick Start

Follow these steps to deploy CrunchCo Control Tower on a Windows machine.

### Step 1: Open PowerShell as Administrator

1. Search for **PowerShell** in Windows Start menu
2. Select **Run as administrator**.
3. Approve the permission prompt if Windows asks.

Keep this PowerShell window open for the following steps.

### Step 2: Make sure the prerequisites are ready

Before continuing, verify that:

- Docker Desktop is installed and running.
- Git is installed.
- Docker Desktop has finished starting.
- You have access to the required InterSystems container images.
- You have a stable internet connection.
- At least 10 GB of free disk space is available. 15–20 GB is recommended.

You can verify Git and Docker with:

```powershell
git --version
docker --version
docker compose version
```

Make sure Docker is running:

```powershell
docker info
```

### Step 3: Check whether the required ports are free

CrunchCo uses the following TCP ports:

| Port | Service |
|---|---|
| 1972 | InterSystems IRIS |
| 52773 | InterSystems IRIS |
| 18073 | InterSystems Web Gateway |
| 8080 | CrunchCo Control Tower |
| 3000 | SCO Workbench |

Run this PowerShell command to check all five ports:

```powershell
$ports = 1972, 52773, 18073, 8080, 3000

foreach ($port in $ports) {
    $connection = Get-NetTCPConnection -LocalPort $port -State Listen -ErrorAction SilentlyContinue

    if ($connection) {
        Write-Host "Port $port is already in use." -ForegroundColor Red
    }
    else {
        Write-Host "Port $port is available." -ForegroundColor Green
    }
}
```

**Important:** All five ports should be available before starting the deployment. If a port is already in use, identify and stop the application using it before proceeding.

### Step 4: Clone the GitHub repository

Run:

```powershell
git clone --recurse-submodules https://github.com/Sundhar1710/crunchco-control-tower.git
```

This downloads the CrunchCo Control Tower project along with its SCO Workbench Git submodule.

**Important:** Use `--recurse-submodules` when cloning. The SCO Workbench is required for the deployment.

### Step 5: Navigate to the project folder

Run:

```powershell
cd crunchco-control-tower
```

You should now be inside the folder containing `setup.ps1` and `docker-compose.yml`.

You can verify the folder contents with:

```powershell
dir
```

You should see the project files and folders, including:

- `setup.ps1`
- `docker-compose.yml`
- `dataset`
- `scripts`
- `src`
- `sco-workbench`

### Step 6: Allow PowerShell script execution

Run the following command in PowerShell:

```powershell
Set-ExecutionPolicy -Scope Process -ExecutionPolicy Bypass
```

PowerShell will display a confirmation message asking whether you want to change the execution policy.

When prompted with the following options:

```text
[Y] Yes  [A] Yes to All  [N] No  [L] No to All  [S] Suspend  [?] Help
```

**Enter `A` and press Enter** to confirm.


This allows the setup script to run in the current PowerShell session. It does not permanently change the machine-wide execution policy.

### Step 7: Run the setup script

Run:

```powershell
.\setup.ps1
```

The setup process will automatically build and start the required Docker services, initialize IRIS, import application classes, load datasets, configure the application, and prepare the deployment.

**Wait until the script displays:**

```text
CrunchCo setup completed!
```

The initial deployment may take several minutes because Docker needs to download and build the required images and initialize the application.

### Step 8: Open CrunchCo Control Tower

Once setup completes, open your browser:

**http://localhost:8080**

That's it! Your CrunchCo Control Tower deployment is ready.

---
## Technology Bonus Table

| Bonus Title | Proof | Added |
|---|---|---|
| Docker Container Usage | Docker Compose configuration and automated setup: [docker-compose.yml](./docker-compose.yml), [setup.ps1](./setup.ps1). | + |
| Find a Bug in Supply Chain Orchestrator | [#125](https://github.com/intersystems-community/sco-bug-reports/issues/125) - SCO Workbench restores the previous KPI description after it is cleared. | + |
| Complete the Survey | Completed by the author on Dec 20, 2026, using the contest survey. | + |

## 1. Project Overview

CrunchCo Control Tower is designed to improve supply chain visibility and help users identify potential operational risks.

### Key Features

- **Supply Chain Dashboard:** Centralized dashboard for monitoring important supply chain information.
- **Inventory Monitoring:** View product inventory and monitor inventory levels against configured thresholds.
- **Supplier Performance:** Monitor supplier delivery performance and identify late deliveries.
- **Warehouse Humidity Monitoring:** Track warehouse humidity conditions and maintain humidity history.
- **Expiry Monitoring:** Identify products and lots approaching their expiry dates.
- **Issue Management:** View supply chain issues and related operational information.
- **KPI Analytics:** Display key performance indicators using InterSystems SCO analytics capabilities.
- **Weather Integration:** Retrieve external weather information to support warehouse monitoring.

## 2. Technology Stack

| Component | Technology |
|---|---|
| Supply Chain Platform | InterSystems Supply Chain Orchestrator 2026.1 |
| Data Platform | InterSystems IRIS |
| Backend | ObjectScript |
| Integration | InterSystems IRIS REST APIs |
| Frontend | HTML, CSS, JavaScript |
| Charts | Chart.js |
| Web Server | NGINX |
| Web Gateway | InterSystems Web Gateway |
| Workbench | InterSystems SCO Workbench |
| Deployment | Docker and Docker Compose |

## 3. Architecture

The application uses Docker Compose to run the required services.

```text
                User / Browser
                      |
                      v
             CrunchCo Control Tower
                  (Port 8080)
                      |
                      v
                    NGINX
                      |
                      v
                Web Gateway
                      |
                      v
              InterSystems IRIS
             Supply Chain Orchestrator
                      |
             +--------+--------+
             |                 |
             v                 v
       ObjectScript       Supply Chain
       Classes and APIs   Data and KPIs

       SCO Workbench (Port 3000)
              |
              v
       InterSystems IRIS
```

### Docker Services

| Service | Description | Port |
|---|---|---|
| `sco` | InterSystems SCO and IRIS | 1972, 52773 |
| `webgateway` | InterSystems Web Gateway | 18073 |
| `controltower` | CrunchCo dashboard using NGINX | 8080 |
| `workbench` | SCO Workbench | 3000 |

## 4. Project Structure

```text
crunchco-control-tower/
├── crunchco-control-tower/  # Dashboard frontend
├── dataset/                 # Sample CSV datasets
├── scripts/                 # IRIS bootstrap scripts
├── sco-workbench/           # SCO Workbench Git submodule
├── src/                     # ObjectScript classes and KPI export
├── webgateway/              # Web Gateway configuration
├── docker-compose.yml
├── setup.ps1
├── .gitignore
└── README.md
```

## 5. Prerequisites

Before setting up the project, make sure you have:

1. Windows 10 or Windows 11.
2. Docker Desktop installed and running.
3. Docker Compose available through Docker Desktop.
4. Git installed.
5. Access to the InterSystems container registry and permission to pull the required InterSystems images.
6. A stable internet connection for downloading the required container images.

### Disk Space Requirements

- **Minimum:** 10 GB of free disk space.
- **Recommended:** 15–20 GB of free disk space.

The SCO container image, Workbench build, other container images, and persistent Docker volumes require disk space.

### Container Images

The project uses the following images:

- `containers.intersystems.com/intersystems/supplychainorchestrator-community:2026.1-1.7.3`
- `containers.intersystems.com/intersystems/webgateway:2026.1`
- `nginx:alpine`

**Important:** Access to the InterSystems images may require registry authentication and the appropriate license or entitlement.

## 6. Clone the Repository

The complete cloning and navigation instructions are provided in the [Quick Start](#quick-start) section.

For reference, the clone command is:

```powershell
git clone --recurse-submodules https://github.com/Sundhar1710/crunchco-control-tower.git
```

The `--recurse-submodules` option ensures that the SCO Workbench dependency is downloaded along with the main repository.

## 7. Default Credentials

The deployment uses the following default credentials:

| Setting | Value |
|---|---|
| Username | `SuperUser` |
| Password | `sys` |

These credentials are configured in `docker-compose.yml` and are used by the SCO/IRIS container and Workbench.

**During setup:** If the system asks you to enter the IRIS/SCO credentials, use:

- Username: `SuperUser`
- Password: `sys`

**To change the credentials:**

1. Open `docker-compose.yml` in the project root.
2. Update the credentials under the `sco` service.
3. Update the corresponding `SCO_USER` and `SCO_PASSWORD` values under the `workbench` service.
4. Make sure the credentials match the actual credentials configured in the IRIS/SCO instance.
5. Save the file and restart the deployment if required.

## 8. Run the Application

The easiest way to run the application is to follow the complete [Quick Start](#quick-start) instructions.

Make sure you execute `setup.ps1` from the project root, where `setup.ps1` and `docker-compose.yml` are located.

```powershell
.\setup.ps1
```

**Note:** If Docker fails to pull an InterSystems container image due to authentication, log in to the InterSystems container registry using:

```powershell
docker login containers.intersystems.com
```

Then run `.\setup.ps1` again.

### What the Setup Script Does

1. Builds the SCO Workbench service and starts the Docker containers.
2. Waits for the InterSystems IRIS instance to become ready.
3. Imports the CrunchCo ObjectScript classes.
4. Loads the supplied CSV datasets into the corresponding data classes.
5. Imports the KPI configuration data.
6. Creates the required web application and SSL configuration.
7. Registers and starts the required SCO production components.
8. Creates the configured background tasks.
9. Checks the deployment result and displays the container status.

Wait until the script reports:

```text
CrunchCo setup completed!
```

No separate manual class import, CSV loading, or KPI import is required.

## 9. Access the Application

Once the deployment is running, access the following URLs:

| Application | URL |
|---|---|
| CrunchCo Control Tower | http://localhost:8080 |
| SCO Workbench | http://localhost:3000 |
| InterSystems Management Portal | http://localhost:18073/csp/sys/UtilHome.csp |
| InterSystems Web Gateway | http://localhost:18073 |

### Default Management Portal Login

| Setting | Value |
|---|---|
| Username | `SuperUser` |
| Password | `sys` |

## 10. Verify Docker Services

To check the running containers:

```powershell
docker compose ps
```

To view the logs:

```powershell
docker compose logs -f
```

To view logs for a specific service:

```powershell
docker compose logs -f sco
```

To restart the services:

```powershell
docker compose restart
```

To stop the services without deleting their persistent data:

```powershell
docker compose stop
```

To start them again:

```powershell
docker compose start
```

## 11. Data Initialization

The project includes sample supply chain datasets in the `dataset/` directory.

During deployment, the bootstrap process automatically:

- Imports the supplied CSV datasets into their corresponding InterSystems data classes.
- Imports the KPI configuration from `src/KpiData.xml`.
- Executes the application initialization process.

These operations are performed by `setup.ps1`. No separate manual data initialization is required.

## 12. Persistent Storage

Docker volumes are configured to preserve important application data.

| Volume | Purpose |
|---|---|
| `sco-data` | Persistent SCO/IRIS data |
| `workbench-data` | Persistent Workbench data |

Stopping or restarting the containers does not intentionally remove the stored data.

**Important:** Avoid using `docker compose down -v` unless you intentionally want to delete the persistent data associated with the deployment.

## 13. Troubleshooting

### Docker is not running

Make sure Docker Desktop is open and its engine is running.

Verify using:

```powershell
docker info
```

### A required port is already in use

Run the port-check command from the [Quick Start](#quick-start) section.

Identify the application using the occupied port and stop it before starting CrunchCo.

### InterSystems image pull fails

Verify that you can access the InterSystems container registry and that you have the required permissions.

You can authenticate using:

```powershell
docker login containers.intersystems.com
```

Then retry:

```powershell
.\setup.ps1
```

### SCO takes time to start

The initial startup may take several minutes. The setup script waits for IRIS readiness before continuing.

### Dashboard is not loading

Check the container status:

```powershell
docker compose ps
```

Check the dashboard and Web Gateway logs:

```powershell
docker compose logs controltower
docker compose logs webgateway
```

### Workbench is not loading

Check the Workbench logs:

```powershell
docker compose logs workbench
```

Make sure the `sco-workbench` submodule was downloaded correctly.

You can verify the submodule using:

```powershell
git submodule status
```

### REST API returns an error

Check the SCO and Web Gateway logs:

```powershell
docker compose logs sco
docker compose logs webgateway
```

Also verify that the CrunchCo web application was successfully created during initialization.

### Setup script fails

Make sure:

- Docker Desktop is running.
- All required ports are available.
- The repository was cloned with `--recurse-submodules`.
- The InterSystems images are accessible.
- You are running PowerShell from the project root.

Then review the error displayed by `setup.ps1` and the Docker logs.

## 14. Important Notes

- Clone the repository using `--recurse-submodules`.
- Do not remove the `sco-workbench` directory or its Git submodule configuration.
- Do not delete Docker volumes if you want to preserve application data.
- Ensure the required InterSystems images are accessible before running the setup.
- The supplied datasets are used for the project demonstration.
- Default credentials are intended for this demonstration environment and should not be reused in production.

## 15. Third-Party Components and Licensing

This repository includes a Git submodule referencing the InterSystems Community SCO Workbench:

https://github.com/intersystems-community/sco-workbench

The submodule retains its own upstream repository and licensing information.

InterSystems Supply Chain Orchestrator, InterSystems IRIS, and their container images remain subject to their respective ownership, license terms, and usage restrictions.

The CrunchCo project does not claim ownership of third-party software or trademarks.

Refer to the applicable contest rules and third-party licenses before redistributing or reusing any project components.

---

## 16. Project Goal

CrunchCo Control Tower demonstrates how InterSystems Supply Chain Orchestrator and InterSystems IRIS can be used to build an integrated supply chain visibility solution.

The goal is to bring operational data, monitoring, analytics, and actionable insights together in one centralized control tower.

**Built for the InterSystems SCO Holiday Rush Programming Challenge.**

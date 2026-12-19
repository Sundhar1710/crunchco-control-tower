<div align="center">

# CrunchCo Control Tower

**An intelligent supply chain visibility and analytics solution powered by InterSystems Supply Chain Orchestrator and InterSystems IRIS.**

*Built for the InterSystems SCO Holiday Rush Programming Challenge.*

</div>

---

CrunchCo Control Tower provides a centralized view of supply chain operations, helping users monitor inventory, track supplier performance, identify operational issues, and gain insights through dashboards and KPIs.

The solution combines InterSystems Supply Chain Orchestrator (SCO), InterSystems IRIS, ObjectScript, REST APIs, and a web-based dashboard into one deployable application.

**TL;DR:** clone the repository, run `.\setup.ps1` in PowerShell, wait for `CrunchCo setup completed!`, and open the dashboard at http://localhost:8080.

| At a glance | |
|---|---|
| **Dashboard** | http://localhost:8080 |
| **SCO Workbench** | http://localhost:3000 |
| **Management Portal** | http://localhost:52773 |
| **Platform** | Windows 10/11 with Docker Desktop |
| **Setup command** | `.\setup.ps1` |

---

## Documentation

- [Introduction](#introduction)
- [Prerequisites](#prerequisites)
- [Clone the Repository](#clone-the-repository)
- [Setup Instructions](#setup-instructions)
- [Default Credentials](#default-credentials)
- [Access the Application](#access-the-application)
- [Architecture](#architecture)
- [Project Structure](#project-structure)
- [Verify Docker Services](#verify-docker-services)
- [Data Initialization and Persistent Storage](#data-initialization-and-persistent-storage)
- [Troubleshooting](#troubleshooting)
- [Third-Party Components and Licensing](#third-party-components-and-licensing)

---

## Quick Start

The shortest path from a fresh Windows laptop to a running dashboard. New to this? See [Prerequisites](#prerequisites) first.

**1. Clone the repository with its submodule**

```powershell
git clone --recurse-submodules https://github.com/Sundhar1710/crunchco-control-tower.git
```

**2. Go into the project directory**
Open PowerShell (Administrator mode is recommended).

Navigate to the folder where you want to clone the project, or enter the project directory if you have already cloned it.

### 2. Go to the Project Directory

```powershell
cd <Your Project Path>
```

**Example:**

```powershell
cd D:\InterSystemsContest\crunchco-control-tower
```

Replace the example path with your actual project directory.

### 3. Make sure Docker Desktop is open and running

Wait until its engine reports it is running.

### 4. Run the setup script

```powershell
.\setup.ps1
```

**5. Wait for this message** (the first start can take several minutes):

```text
CrunchCo setup completed!
```

**6. Open the dashboard:** http://localhost:8080

> If Docker cannot pull an InterSystems image, run `docker login containers.intersystems.com` and then `.\setup.ps1` again. More help is in [Troubleshooting](#troubleshooting).

[↑ Back to navigation](#documentation)

---

## Introduction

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

### Technology Stack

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

### Project Goal

CrunchCo Control Tower demonstrates how InterSystems Supply Chain Orchestrator and InterSystems IRIS can be used to build an integrated supply chain visibility solution.

The goal is to bring operational data, monitoring, analytics, and actionable insights together in one centralized control tower.

[↑ Back to navigation](#documentation)

---

## Prerequisites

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

> **Important:** Access to the InterSystems images may require registry authentication and the appropriate license or entitlement.

[↑ Back to navigation](#documentation)

---

## Clone the Repository

Open PowerShell and run:

```powershell
git clone --recurse-submodules https://github.com/Sundhar1710/crunchco-control-tower.git
```

This downloads the CrunchCo Control Tower project along with its SCO Workbench Git submodule.

The `--recurse-submodules` option ensures that the Workbench dependency is downloaded along with the main repository.

After cloning, navigate into the project directory:

```powershell
cd <Your Project Path>
```

**Example:**

```powershell
cd D:\InterSystemsContest\crunchco-control-tower
```

Replace the example path with your actual project directory.

## Run the Setup

Make sure Docker Desktop is open and running. Wait until its engine reports that it is running.

From inside the project directory, run the setup script:

```powershell
.\setup.ps1
```

**Wait for the setup process to complete.** It may take several minutes while Docker downloads the required images, starts the containers, and initializes the application.

Do not close PowerShell or interrupt the setup process.

Once setup completes successfully, you should see:

```text
CrunchCo setup completed!
```

[↑ Back to navigation](#documentation)

---

## Setup Instructions

Make sure Docker Desktop is running.

Open PowerShell and navigate to the project directory where `setup.ps1` and `docker-compose.yml` are located.

For example, if the project is located at `C:\crunchcotower`:

```powershell
cd C:\crunchcotower
```

Run the setup script:

```powershell
.\setup.ps1
```

**That's it!** The setup script handles the Docker deployment and application initialization automatically.

> **Note:** If Docker fails to pull an InterSystems container image due to authentication, log in to the InterSystems container registry using:
>
> ```powershell
> docker login containers.intersystems.com
> ```
>
> Then run `.\setup.ps1` again.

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

### Important Notes

- Clone the repository using `--recurse-submodules`.
- Do not remove the `sco-workbench` directory or its Git submodule configuration.
- Do not delete Docker volumes if you want to preserve application data.
- Ensure the required InterSystems images are accessible before running the setup.
- The supplied datasets are used for the project demonstration.
- Default credentials are intended for this demonstration environment and should not be reused in production.

[↑ Back to navigation](#documentation)

---

## Default Credentials

The deployment uses the following default credentials:

| Setting | Value |
|---|---|
| Username | `SuperUser` |
| Password | `sys` |

These credentials are configured in `docker-compose.yml` and are used by the SCO/IRIS container and Workbench.

**During setup:** If the system asks you to enter the IRIS/SCO credentials, use:

- Username: `SuperUser`
- Password: `sys`

### Changing the Credentials

1. Open `docker-compose.yml` in the project root.
2. Update the credentials under the `sco` service.
3. Update the corresponding `SCO_USER` and `SCO_PASSWORD` values under the `workbench` service.
4. Make sure the credentials match the actual credentials configured in the IRIS/SCO instance.
5. Save the file and restart the deployment if required.

[↑ Back to navigation](#documentation)

---

## Access the Application

Once the deployment is running, access the following URLs:

| Application | URL |
|---|---|
| CrunchCo Control Tower | http://localhost:8080 |
| SCO Workbench | http://localhost:3000 |
| InterSystems Management Portal | http://localhost:52773 |
| InterSystems Web Gateway | http://localhost:18073 |

[↑ Back to navigation](#documentation)

---

## Architecture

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

[↑ Back to navigation](#documentation)

---

## Project Structure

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

[↑ Back to navigation](#documentation)

---

## Verify Docker Services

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

[↑ Back to navigation](#documentation)

---

## Data Initialization and Persistent Storage

### Data Initialization

The project includes sample supply chain datasets in the `dataset/` directory.

During deployment, the bootstrap process automatically:

- Imports the supplied CSV datasets into their corresponding InterSystems data classes.
- Imports the KPI configuration from `src/KpiData.xml`.
- Executes the application initialization process.

These operations are performed by `setup.ps1`. No separate manual data initialization is required.

### Persistent Storage

Docker volumes are configured to preserve important application data.

| Volume | Purpose |
|---|---|
| `sco-data` | Persistent SCO/IRIS data |
| `workbench-data` | Persistent Workbench data |

Stopping or restarting the containers does not intentionally remove the stored data.

[↑ Back to navigation](#documentation)

---

## Troubleshooting

### Docker is not running

Make sure Docker Desktop is open and its engine is running.

### PowerShell will not run `setup.ps1`

On a fresh Windows laptop, PowerShell may block scripts. Run the script with a one-time bypass instead:

```powershell
powershell -ExecutionPolicy Bypass -File .\setup.ps1
```

### InterSystems image pull fails

Verify that you can access the InterSystems container registry and that you have the required permissions.

You can authenticate using:

```powershell
docker login containers.intersystems.com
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

### REST API returns an error

Check the SCO and Web Gateway logs:

```powershell
docker compose logs sco
docker compose logs webgateway
```

Also verify that the CrunchCo web application was successfully created during initialization.

[↑ Back to navigation](#documentation)

---

## Third-Party Components and Licensing

This repository includes a Git submodule referencing the InterSystems Community SCO Workbench:

https://github.com/intersystems-community/sco-workbench

The submodule retains its own upstream repository and licensing information.

InterSystems Supply Chain Orchestrator, InterSystems IRIS, and their container images remain subject to their respective ownership, license terms, and usage restrictions.

The CrunchCo project does not claim ownership of third-party software or trademarks.

Refer to the applicable contest rules and third-party licenses before redistributing or reusing any project components.

[↑ Back to navigation](#documentation)

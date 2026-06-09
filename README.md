# RideCo Operations Platform
### Data Engineering Capstone — Multi-Cloud Production Pipeline

A production-grade ride-sharing data platform built across **Azure**, **GCP**, and **Snowflake** — provisioned with Terraform, orchestrated with Kubernetes, transformed via Databricks, and deployed through GitHub Actions CI/CD.

---

## Table of Contents

1. [Problem Statement](#1-problem-statement)
2. [Project Scope](#2-project-scope)
3. [System Architecture](#3-system-architecture)
4. [Technology Stack](#4-technology-stack)
5. [Dataset](#5-dataset)
6. [Task 1 — Terraform: Infrastructure Provisioning](#6-task-1--terraform-infrastructure-provisioning)
7. [Task 2 — Kubernetes: Multi-Job Ingestion Layer](#7-task-2--kubernetes-multi-job-ingestion-layer)
8. [Task 3 — Azure Lakehouse: Medallion Architecture](#8-task-3--azure-lakehouse-medallion-architecture)
9. [Task 4 — Azure Synapse: Operational Analytics](#9-task-4--azure-synapse-operational-analytics)
10. [Task 5 — GCP Dataflow + BigQuery: Market Analysis](#10-task-5--gcp-dataflow--bigquery-market-analysis)
11. [Task 6 — Snowflake: Strategic Analytics](#11-task-6--snowflake-strategic-analytics)
12. [Task 7 — GitHub Actions: CI/CD Pipeline](#12-task-7--github-actions-cicd-pipeline)
13. [Security Architecture](#13-security-architecture)
14. [Engineering Reflection](#14-engineering-reflection)

---

## 1. Problem Statement

Ride-sharing operations generate continuous, high-velocity data across trips, drivers, ratings, and dynamic pricing — data that lives in disconnected systems and is rarely analysed in a unified, governed way. This leads to:

- **Delayed Insights:** City-level revenue and driver KPIs require manual extraction and reconciliation.
- **No Governance:** PII (driver names, license plates) has no masking or access control by default.
- **Siloed Analytics:** Operational reporting (Synapse), market-level trends (BigQuery), and strategic planning (Snowflake) exist on separate platforms with no shared lineage.
- **No Audit Trail:** Schema changes go undetected; data shared with external partners has no tracking.

**RideCo Operations Platform solves this** — a fully automated, multi-cloud data lakehouse that ingests raw CSVs, applies Medallion transformations, serves three analytics consumers (Synapse, BigQuery, Snowflake), and is governed end-to-end with CI/CD, PII masking, time travel, and secure data sharing.

---

## 2. Project Scope

The platform covers **seven distinct engineering tasks**, each representing a production concern:

| Task | Responsibility | Primary Technology |
|------|---------------|-------------------|
| Task 1 | Cloud infrastructure provisioning | Terraform (Azure + GCP + Snowflake) |
| Task 2 | Batch data ingestion to data lake | Kubernetes Jobs + Python |
| Task 3 | Medallion data transformation | Databricks (Delta Lake) on ADLS Gen2 |
| Task 4 | Operational analytics & dashboards | Azure Synapse Dedicated SQL Pool |
| Task 5 | Market analysis pipeline | GCP Dataflow (Apache Beam) + BigQuery |
| Task 6 | Strategic analytics & governance | Snowflake (PII masking, time travel, data sharing) |
| Task 7 | Deployment automation | GitHub Actions (dev → staging → prod) |

---

## 3. System Architecture

<img width="923" height="478" alt="image" src="https://github.com/user-attachments/assets/4394e508-7b08-4a0b-bc1e-3731b8be45f8" />

### Data Flow Summary

```
Raw CSV Files (drivers, trips, ratings, pricing)
        │
        ▼
Kubernetes Jobs → ADLS Gen2 [Bronze Container]
                        │
                  Databricks (Delta Lake)
                        │
          ┌─────────────┴─────────────┐
       Silver Layer               Silver Layer
    (cleaned + enriched)       (cleaned + enriched)
          │                          │
       Gold Layer                Gold Layer
          │                          │
  ┌───────┼────────┐                 │
  ▼       ▼        ▼                 ▼
Synapse Snowflake  GCS ──► Dataflow ──► BigQuery
```

---

## 4. Technology Stack

| Layer | Technology | Detail |
|-------|-----------|--------|
| Infrastructure as Code | Terraform | Azure, GCP, and Snowflake providers in a single project |
| Container Orchestration | Kubernetes (minikube) | Jobs, CronJobs, ConfigMaps, Secrets |
| Data Ingestion | Python + Kubernetes Jobs | One Job per CSV file |
| Data Lake | Azure Data Lake Storage Gen2 | Four containers: `bronze`, `silver`, `gold`, `archive` |
| Transformation | Databricks (Delta format) | Notebooks per layer; secrets via Azure Key Vault |
| Orchestration (ADF) | Azure Data Factory | Pipeline coordination across ADLS layers |
| Operational Analytics | Azure Synapse Analytics | Dedicated SQL Pool, Columnstore Indexes |
| Strategic Analytics | Snowflake | X-SMALL warehouse, PII masking, time travel, data sharing |
| Market Analysis | GCP Dataflow (Apache Beam) + BigQuery | `CoGroupByKey` streaming merge |
| CI/CD | GitHub Actions | Environment promotion with Workload Identity Federation |
| Authentication (GCP) | Workload Identity Federation | Keyless, OIDC-based — no JSON service account keys |

---

## 5. Dataset

| File | Rows | Description |
|------|------|-------------|
| `trips.csv` | 4,000 | Trip records — fares, surge multipliers, status, city, vehicle type |
| `ratings.csv` | 3,000 | Post-trip ratings — cleanliness, punctuality, communication scores |
| `drivers.csv` | 300 | Driver profiles — join date, rating, vehicle info, license plate |
| `pricing.csv` | 30 | Dynamic pricing config — per city and vehicle type |

**Total:** 7,330 records across 4 files.

---

## 6. Task 1 — Terraform: Infrastructure Provisioning

Provisions all cloud infrastructure across three providers from a single Terraform project. Each provider is configured with its own authentication block and operates in parallel — Terraform downloads provider plugins independently and manages API calls separately per provider.

### Resources Created

**Azure (East US 2 / Central India)**

| Resource | Detail |
|----------|--------|
| Resource Group | `rideco-dev-rg` |
| ADLS Gen2 Storage | Four containers: `bronze`, `silver`, `gold`, `archive` |
| Azure Data Factory | System-assigned managed identity |
| Synapse Workspace | Central India; Dedicated SQL Pool at DW100c |

**GCP (us-central1)**

| Resource | Detail |
|----------|--------|
| GCS Bucket | `rideco-dev-gold-data` |
| BigQuery Dataset | `rideco_analytics` |
| BigQuery Tables | `city_summary`, `driver_performance` |

**Snowflake**

| Resource | Detail |
|----------|--------|
| Database | `RIDECO` |
| Schema | `OPS` |
| Warehouse | `RIDECO_WH` — X-SMALL, auto-suspend after 120s |
| Role + User | `ANALYST` role, `ANALYST_USER` — least-privilege access |

### State Isolation Strategy

Each environment uses a dedicated state file in an Azure blob container. Shared state across environments is dangerous — a `terraform destroy` in dev would remove prod resources because Terraform tracks resources by state file with no inherent environment boundary.

| Environment | State File | Trigger |
|-------------|-----------|---------|
| Dev | `dev.tfstate` | Push to any branch |
| Staging | `staging.tfstate` | Merge to `main` |
| Production | `prod.tfstate` | Manual reviewer approval |

### Common Tags (`locals.tf`)

All resources across all three clouds receive consistent tags defined once in `locals.tf`:

| Tag | Value |
|-----|-------|
| `project` | `rideco` |
| `environment` | dev / staging / prod |
| `managed_by` | terraform |
| `created_date` | auto-computed at apply time |

---

## 7. Task 2 — Kubernetes: Multi-Job Ingestion Layer

Deploys CSV ingestion as Kubernetes **Jobs** — one per CSV file — reflecting the batch, run-to-completion nature of file upload.

### Why Jobs, Not Deployments

A Deployment keeps pods alive indefinitely — correct for web servers and APIs, wasteful for one-time batch uploads. A Kubernetes **Job** runs a pod to completion and stops, freeing resources immediately. Using a Deployment here would leave idle pods running after the upload finishes.

### Job Architecture

| Job | Source File | Restart Policy | Backoff Limit |
|-----|------------|----------------|---------------|
| `ingest-trips` | `trips.csv` | Never | 2 |
| `ingest-drivers` | `drivers.csv` | Never | 2 |
| `ingest-ratings` | `ratings.csv` | Never | 2 |
| `ingest-pricing` | `pricing.csv` | Never | 2 |

A **CronJob** wraps the trips ingestion Job and runs daily at `01:00 UTC` with `concurrencyPolicy: Forbid` — preventing a new run from starting if the previous one has not completed.

### Shared ConfigMap and Secret

A single ConfigMap and Secret are shared across all four Jobs to avoid duplicating configuration:

- **ConfigMap**: Non-sensitive config — target container name (`bronze`), log level (`INFO`)
- **Secret**: ADLS connection string — injected via `env.valueFrom`, never inline in Job YAML

### Monitoring

```bash
kubectl get jobs                      # list all jobs
kubectl describe job <name>           # inspect events and conditions
kubectl logs job/<name>               # view output from completed pod
```

---

## 8. Task 3 — Azure Lakehouse: Medallion Architecture

Built using Databricks notebooks reading and writing **Delta format** files across three layers in ADLS Gen2. The ADLS connection is secured via **Azure Key Vault** — the storage account key is stored as a secret and retrieved via a Databricks secret scope, so credentials never appear in notebook code.

### Bronze Layer

Raw CSV files land in `bronze/raw/` via Kubernetes Jobs. Databricks reads each CSV and writes it as Delta format into `bronze/batch_delta/`, creating a typed, immutable foundation for downstream processing.

### Silver Layer

**Trips transformation:**
- `trip_start_time` cast from String → Timestamp
- Derived columns: `trip_date` (DATE), `trip_hour` (INTEGER), `trip_day_of_week` (INTEGER)
- Computed column: `driver_earnings = total_fare × 0.75` (75% driver payout)
- Filter: trips with status `In Progress` excluded as incomplete records

**Drivers transformation:**
- `years_on_platform` = `(today − join_date).days / 365.25`
- `performance_tier` assigned via conditional logic:

| Rating | Tier |
|--------|------|
| ≥ 4.7 | Gold |
| ≥ 4.4 | Silver |
| < 4.4 | Bronze |

**Ratings transformation:**
- Enriched by joining to Silver trips table on `trip_id`
- Pulls `pickup_city` and `vehicle_type` from trip record — giving each rating its geographic and vehicle context

### Gold Layer

| Output Table | Granularity | Key Metrics |
|---|---|---|
| `driver_kpis` | Per driver per month | Total trips, completed trips, cancellation rate, avg fare, total earnings, avg rating, avg cleanliness / punctuality / communication |
| `city_revenue` | Per city per day | Total trips, completed trips, surge trips, total revenue, surge revenue, avg fare, avg duration, avg distance, avg surge multiplier |
| `pricing_effectiveness` | Per vehicle type per city | Trips with/without surge, avg fare both conditions, revenue uplift %, avg driver rating both conditions |

---

## 9. Task 4 — Azure Synapse: Operational Analytics

### Table Distribution Strategy

Synapse Dedicated SQL Pool distributes data across **60 compute nodes**. Choosing the right distribution eliminates data shuffling during analytical queries.

| Table | Distribution | Justification |
|-------|-------------|---------------|
| `DRIVER_KPIS` | `HASH(driver_id)` | Per-driver aggregations co-locate all months for one driver on the same node — no shuffle |
| `CITY_REVENUE` | `HASH(city)` | Queries always group by city — hashing ensures all dates for the same city land on the same node |
| `PRICING_EFFECTIVENESS` | `REPLICATE` | Small reference table (~30 rows) — a full copy on every node eliminates join data movement entirely |

All three tables use **Clustered Columnstore Index** — optimal for analytical workloads with large scans and aggregations.

### Data Load

Gold layer Parquet files loaded from ADLS Gen2 using `COPY INTO` with **Managed Identity** authentication. The Synapse workspace managed identity was granted `Storage Blob Data Contributor` on the ADLS account — keyless access from within Synapse.

### Dashboard Queries

| Query | Description |
|-------|-------------|
| **4.2a — Daily Operations** | City-level metrics for the most recent date: total trips, completion rate, total revenue, surge revenue %, avg fare, avg trip duration. Ordered by revenue descending. |
| **4.2b — Churn Risk Drivers** | Drivers in the most recent month with cancellation rate > 0.10 or avg rating < 4.2 and sufficient trip history. Returns driver ID, performance tier, city, cancellation rate, avg rating. |
| **4.2c — Week-over-Week Revenue Growth** | Uses `LAG()` window function partitioned by city, ordered by week start date — computes weekly revenue vs prior week and percentage growth rate. |

---

## 10. Task 5 — GCP Dataflow + BigQuery: Market Analysis

### Dataflow Pipeline Architecture

The pipeline reads from two GCS sources in parallel and merges them using Apache Beam's `CoGroupByKey` transform:

```
GCS: city_revenue parquet
        │
        ▼
   Parse → Filter nulls → GroupByKey → Aggregate monthly revenue metrics
                                               │
                                               ├──── CoGroupByKey ──── BigQuery: city_market_monthly
                                               │
   Parse → Filter nulls → GroupByKey → Aggregate driver KPI metrics
        ▲
        │
GCS: driver_kpis parquet
```

**Branch 1 — City Revenue:** Groups daily rows by `(city, year, month)` and computes: total monthly revenue, total trips, avg daily trips, peak surge multiplier, surge revenue share.

**Branch 2 — Driver KPIs:** Groups by the same key and computes: active driver count (≥1 completed trip) and avg driver rating per city per month.

Both branches are joined by key via `CoGroupByKey`, merged into a single row per city-month, and written to `city_market_monthly` in BigQuery.

### BigQuery Retention Queries

| Query | Description |
|-------|-------------|
| **5.2a — Cohort Retention** | Defines a rider's cohort as the month of their first completed trip. Computes what % of each cohort returned in subsequent months. Self-join on first-trip date, grouped by cohort month and months since first trip. |
| **5.2b — Market Churn Signal** | Computes avg trips per rider per month by city. Uses `LAG()` to detect consecutive months of declining frequency. Result: no flagged cities — stable or growing engagement across all markets. |
| **5.2c — Cash Compliance Risk** | Analyses payment method distribution across city × vehicle type. Flags any combination where Cash payments exceed **30% of completed trips** as a potential compliance risk. |

---

## 11. Task 6 — Snowflake: Strategic Analytics

### Tables Loaded

| Source | Tables | Stage |
|--------|--------|-------|
| Azure ADLS (Silver) | `TRIPS`, `DRIVERS`, `RATINGS`, `PRICING` | External stage via ADLS SAS URL |
| GCS (Gold) | `DRIVER_KPIS`, `CITY_REVENUE`, `PRICING_EFFECTIVENESS` | External stage with Storage Integration |

### PII Dynamic Masking (Task 6.1b)

Masking policies applied to three columns in the `DRIVERS` table. Logic is **role-aware** — users with `ACCOUNTADMIN` or `SYSADMIN` see real values; all other roles (including `ANALYST`) see masked output:

| Column | Masking |
|--------|---------|
| `first_name` | Fully masked |
| `last_name` | Fully masked |
| `license_plate` | First 2 characters preserved; remainder replaced with `****` |

### Strategic Queries (Task 6.2)

| Query | Description |
|-------|-------------|
| **6.2a — Pareto Revenue Concentration** | Drivers sorted by total earnings descending. Cumulative sum window accumulates revenue from highest earner downward. Identifies the threshold at which cumulative earnings cross 80% of total platform revenue. |
| **6.2b — Time Travel Simulation** | Inserts a test row with an incorrect revenue value into `CITY_REVENUE`. Queries the table at `AT(OFFSET => -300)` (5 minutes prior) via Snowflake Time Travel — confirms the bad row is absent from the historical snapshot. Row is then deleted to restore the table. |
| **6.2c — Secure Data Share** | Shares `CITY_REVENUE` with an external consumer Snowflake account without copying data. Consumer queries are routed to provider storage; PII masking policies apply automatically; provider can revoke access instantly. Full audit trail in `SNOWFLAKE.ACCOUNT_USAGE.DATA_SHARING_USAGE`. |

### Snowflake Secure Data Share — Flow

```
RideCo Provider Account
  RIDECO.OPS.CITY_REVENUE (live table)
  1. Provider creates Share object
  2. Grants USAGE on database + schema
  3. Grants SELECT on CITY_REVENUE
  4. Adds consumer account to Share
          │
          │  No data is copied or exported.
          │  Data physically stays in provider storage.
          │
          ▼
  Consumer Account
  5. Creates a database FROM SHARE
  6. Queries CITY_REVENUE as read-only
  7. Always sees live, current data
  8. Cannot export or copy underlying data
```

---

## 12. Task 7 — GitHub Actions: CI/CD Pipeline

### Environment Promotion Flow

```
Developer pushes to feature branch
              │
              ▼
     ┌─────────────────────┐
     │     deploy_dev      │  ← runs on every push to any branch except main
     │  terraform init     │    uses dev.tfstate
     │  terraform plan     │
     │  terraform apply    │    provisions Azure DEV + GCP DEV + Snowflake DEV
     └──────────┬──────────┘
                │ PR opened → teammate reviews and approves → merge to main
                ▼
     ┌─────────────────────┐
     │   deploy_staging    │  ← runs automatically on merge to main
     │  terraform init     │    uses staging.tfstate
     │  terraform apply    │    provisions Azure STG + GCP STG + Snowflake STG
     └──────────┬──────────┘
                │ Pipeline pauses → email sent to designated reviewer
                │ Reviewer approves in GitHub Actions UI
                ▼
     ┌─────────────────────┐
     │    deploy_prod      │  ← runs only after manual approval
     │  terraform apply    │    provisions Azure PROD + GCP PROD + Snowflake PROD
     └──────────┬──────────┘
                │
                ▼
     ┌─────────────────────┐
     │    Smoke Tests      │  ← runs automatically after prod apply
     │  Snowflake check    │    RIDECO.OPS.TRIPS has > 1,000 rows
     │  BigQuery check     │    city_market_monthly table is not empty
     │  Synapse check      │    workspace provisioning state = Succeeded
     │  All pass → green   │
     │  Any fail → red     │    team is alerted, deployment is blocked
     └─────────────────────┘
```

### GCP Authentication — Workload Identity Federation

JSON service account keys are disabled in this project's GCP organisation. GitHub Actions authenticates to GCP via **Workload Identity Federation** — a keyless approach:

1. GitHub Actions presents a short-lived OIDC token signed by GitHub
2. GCP verifies the token against a configured Workload Identity Pool and Provider
3. Confirms the token originated from the correct repository (`user/ride-platform`)
4. Grants temporary credentials scoped to the `rideco-terraform-sa` service account
5. Credentials expire automatically when the job ends — no long-lived secret is ever stored

---

## 13. Security Architecture

| Control | Implementation |
|---------|---------------|
| GCP Authentication | Workload Identity Federation — no JSON keys at any layer |
| Azure Authentication | Service Principal with minimum required roles |
| Kubernetes Secrets | ADLS connection strings injected via Secret — never inline in Job YAML |
| Azure Key Vault | Databricks secret scope — storage account key never appears in notebook code |
| Snowflake PII Masking | Dynamic masking on `first_name`, `last_name`, `license_plate` in DRIVERS table |
| Terraform State | State files isolated per environment in separate Azure blob keys |
| Git Hygiene | `terraform.tfvars` and `*.tfstate` excluded via `.gitignore` |
| CI Secrets | All credentials in GitHub Secrets — never committed to code or `.tf` files |

---

## 14. Engineering Reflection

### Three Most Challenging Technical Aspects

**1. Multi-provider Terraform authentication without JSON keys**
Managing authentication across Azure, GCP, and Snowflake required handling three credential systems simultaneously. GCP's restriction on JSON key creation led to adopting Workload Identity Federation, increasing initial setup complexity but significantly improving the overall security posture.

**2. GCP Dataflow zone resource exhaustion**
Free-tier GCP had constrained compute quotas, causing Dataflow jobs to fail across multiple regions. Resolved by switching to `europe-west1` and manually assigning `roles/dataflow.worker` to the default service account.

**3. Synapse Dedicated Pool RBAC isolation**
Synapse uses a separate RBAC system from Azure IAM. The Terraform service principal did not automatically grant user access, requiring explicit assignment of the Synapse Administrator role via Synapse APIs due to Microsoft Graph permission limitations.

### One Architectural Decision to Revisit

The current pipeline writes Gold layer data to ADLS, then uses ADF to copy it to GCS before Dataflow processing. A better design would be a **dual-write from Databricks** directly to both ADLS and GCS, removing the ADF copy step entirely and reducing pipeline latency.

### Scaling to 10× Data Volume (40,000 trips, 3,000 drivers)

| Component | Scaling Action |
|-----------|---------------|
| Synapse | Scale from DW100c → DW500c+; add workload isolation groups |
| Dataflow | Move from batch → streaming using Pub/Sub for near-real-time processing |
| ADLS Gold | Partition by `city` and `date` for efficient downstream querying |
| Snowflake | Enable multi-cluster warehouses for concurrent query isolation |
| BigQuery | Partition on `trip_date`, cluster on `city` to reduce scan cost |

---

*RideCo Operations Platform — Data Engineering Capstone Project*

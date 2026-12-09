# MLOps Template

[![CI](https://github.com/JustVNRR/mlops-template/actions/workflows/ci.yml/badge.svg)](https://github.com/JustVNRR/mlops-template/actions/workflows/ci.yml)
[![License: Apache-2.0](https://img.shields.io/badge/License-Apache_2.0-blue.svg)](LICENSE)
[![Python 3.11+](https://img.shields.io/badge/python-3.11+-3776AB.svg?logo=python&logoColor=white)](https://www.python.org/)
[![Copier](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/copier-org/copier/master/img/badge/badge-grayscale-inverted-border-orange.json)](https://github.com/copier-org/copier)
[![uv](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/astral-sh/uv/main/assets/badge/v0.json)](https://github.com/astral-sh/uv)
[![Ruff](https://img.shields.io/endpoint?url=https://raw.githubusercontent.com/astral-sh/ruff/main/assets/badge/v2.json)](https://github.com/astral-sh/ruff)
![Clouds](https://img.shields.io/badge/clouds-GCP%20%7C%20AWS%20%7C%20Azure-0A66C2.svg)
![Terraform](https://img.shields.io/badge/IaC-Terraform-7B42BC.svg?logo=terraform&logoColor=white)

A [Copier](https://copier.readthedocs.io) template for production-ready Machine Learning projects: reproducible training pipelines, FastAPI model serving, DuckDB SQL-on-Parquet querying, multi-stage Docker images, Terraform IaC, and keyless OIDC/WIF CI/CD across **GCP**, **AWS**, **Azure**, or **local-only**. Runs end-to-end out of the box with no cloud account required.

## Table of Contents

- [Key Features](#key-features)
- [Prerequisites](#prerequisites)
- [Quick Start](#quick-start)
- [Configuring the Template](#configuring-the-template)
  - [Template Options](#template-options)
  - [Cloud Providers](#cloud-providers)
  - [Optional MLOps Modules](#optional-mlops-modules)
- [Inside a Generated Project](#inside-a-generated-project)
  - [Project Structure](#project-structure)
  - [Configuration Files](#configuration-files)
  - [Makefile Commands](#makefile-commands)
  - [Updating from the Template](#updating-from-the-template)
- [Contributing & Testing the Template](#contributing--testing-the-template)

## Key Features

- **End-to-end ML pipeline**: `preprocess` -> `train` -> `evaluate` -> `predict` driven by `make`, supporting synthetic demo data (`demo`), local CSV/Parquet files (`local`), cloud SDK sources, and **DuckDB SQL-on-Parquet** (`duckdb`) over local globs or `gs://` / `s3://` / `az://` buckets.
- **Production serving API (FastAPI)**: `/health/live`, `/health/ready`, `/metrics` (Prometheus), `GET /model`, token-guarded `PUT /model` hot-swap, `/predict`, `/predict_batch`, structured JSON logging, and JSONL prediction audit logs.
- **Data & artifact safety**: Pandera schema validation shared with Pydantic API contracts, typed `pydantic-settings` config, versioned `config/train.yaml`, and SHA-256 checksums + `.meta.json` provenance manifests on every saved model.
- **Multi-stage Docker builds**: builds a lean `serving` image by default (excluding `[training]` extras like DuckDB or BigQuery) and an optional `--target training` image with pre-cached DuckDB cloud extensions (`httpfs` / `azure`).
- **Multi-cloud parity**: Terraform infrastructure, keyless OIDC/WIF GitHub Actions CD, and Makefile operational targets aligned across GCP, AWS, and Azure — or omitted cleanly when targeting local + Docker only (`none`).
- **Quality gates out of the box**: `uv`, `ruff`, `mypy`, tiered `pytest` (in-memory, Docker, cloud), `pre-commit`, and GitHub Actions CI + Trivy container scanning.

## Prerequisites

To generate a project from this template:

| Tool | Role | Install |
|---|---|---|
| **uv** | Python interpreter management, virtualenvs, `uv.lock`, and running `make` commands | [Install uv](https://docs.astral.sh/uv/getting-started/installation/) |
| **Copier** | Interactive project scaffolding (`>= 9`) | `uv tool install copier` |
| **git** | Required by Copier to fetch the template | [Install git](https://git-scm.com/downloads) |

To build and run the generated project: **GNU `make`** and **Docker**. On Windows, run inside **WSL2** so `make` and Unix shell recipes work natively.

## Quick Start

Generate a project interactively and run the full local pipeline:

```bash
copier copy gh:JustVNRR/mlops-template my-ml-project
cd my-ml-project

cp .env.sample .env
uv sync --all-extras          # creates .venv/ and generates uv.lock

make run_pipeline             # preprocess -> train -> evaluate -> predict
make run_local_api            # starts FastAPI at http://127.0.0.1:8000
```

> Commit the generated `uv.lock`: CI workflows (`uv sync --frozen`) and the `Dockerfile` rely on it.

For non-interactive generation (scripts or CI):

```bash
copier copy --defaults \
  -d "project_name=My ML Project" \
  -d "author_name=Jane Doe" \
  -d "author_email=jane@example.com" \
  -d "cloud_provider=aws" \
  gh:JustVNRR/mlops-template my-ml-project
```

## Configuring the Template

### Template Options

| Question | Default | Description |
|---|---|---|
| `project_name` | *(required)* | Human-readable project name used in docs and package metadata |
| `package_name` | derived snake_case | Python import package name under `src/` |
| `version` | `0.1.0` | Initial semantic version (`MAJOR.MINOR.PATCH`) |
| `package_short_description` | `<project_name>` | Package summary in `pyproject.toml` |
| `author_name` | *(required)* | Author name in `pyproject.toml` and open-source `LICENSE` |
| `author_email` | *(required)* | Valid email address in `pyproject.toml` |
| `license` | `Proprietary` | `Proprietary` (no `LICENSE` file) or OSS (`Apache-2.0`, `MIT`, `BSD-3-Clause`, `ISC`, `GPL-3.0-or-later`, `LGPL-3.0-or-later`) |
| `copyright_holder` | `<author_name>` | Shown in `LICENSE` when an open-source license is chosen |
| `cloud_provider` | `gcp` | Target cloud: `gcp`, `aws`, `azure`, or `none` |
| `modules` | all selected | Multi-select: `mlflow`, `prefect`, `monitoring` |

### Cloud Providers

The `cloud_provider` question selects one target cloud (`gcp`, `aws`, `azure`, or `none`). Unselected providers have all of their files, SDK dependencies, Terraform definitions, workflows, and `make` targets omitted from the generated project.

| Capability | `gcp` | `aws` | `azure` | `none` |
|---|---|---|---|---|
| **Model registry (`MODEL_TARGET`)** | GCS (`gcs`) | S3 (`s3`) | Azure Blob (`azure_blob`) | Local disk (`local`) |
| **Native data source** | BigQuery (`bigquery`) | S3 (`s3`) | Azure Blob (`azure_blob`) | `demo` / `local` |
| **DuckDB SQL-on-Parquet** | `gs://` via `gcsfs` | `s3://` via `httpfs` | `az://` via `azure` | Local paths / globs |
| **Cloud SQL warehouse (opt-in)** | BigQuery (`bigquery`) | Amazon Athena (`athena`) | Synapse Serverless (`synapse`) | — |
| **Container registry** | Artifact Registry | Amazon ECR | Azure Container Registry | Local Docker |
| **Serving API** | Cloud Run Service | AWS App Runner | Azure Container Apps | Local Docker (`Dockerfile`) |
| **Training job** | Cloud Run Job | ECS Fargate Task | Container Apps Job | Local / Docker `--target training` |
| **IaC & CD** | Terraform (`google`) + WIF | Terraform (`aws`) + OIDC | Terraform (`azurerm`) + OIDC | — |

> Cloud SQL warehouses are disabled by default in Terraform (`enable_sql_warehouse = false`); enable them only if needed with `make tf_apply TF_VAR_enable_sql_warehouse=true` or use DuckDB directly on Parquet files.

### Optional MLOps Modules

The `modules` multi-select adds cross-cutting MLOps capabilities independently of your cloud choice:

| Module | What it adds | Main entrypoints |
|---|---|---|
| `mlflow` | Experiment tracking (`@mlflow_run`), model registry logging, and alias-based promotion (`champion`) | `MODEL_TARGET=mlflow`, `ml_logic/registry.py` |
| `prefect` | Scheduled retraining workflow with champion-vs-challenger gating and optional drift checks | `make run_workflow`, `make prefect_deploy`, `prefect.yaml` |
| `monitoring` | Statistical data drift detection (Kolmogorov-Smirnov test + PSI) comparing live predictions against training data | `make run_drift_report`, `monitoring/drift.py` |

## Inside a Generated Project

Everything in this section describes a project generated by Copier, not this template repository itself.

### Project Structure

```text
.
├── config/train.yaml           # hyperparameters, split ratio, MAE threshold
├── src/<package_name>/
│   ├── params.py               # typed pydantic-settings config + schema constants
│   ├── api/                    # FastAPI app, schemas, Prometheus metrics, JSONL audit log
│   ├── interface/              # CLI steps (main.py) + optional Prefect flow (workflow.py)
│   ├── monitoring/             # optional KS + PSI drift detection (drift.py)
│   └── ml_logic/               # data loader (+ DuckDB), Pandera schemas, preprocessor, model, registry
├── make/                       # domain Makefiles (pipeline, docker, tests + selected cloud)
├── infra/terraform/            # declarative IaC for GCP, AWS, or Azure (when cloud_provider != none)
├── tests/                      # unit, API, Docker, infrastructure, and integration tests
├── notebooks/                  # data exploration and API usage notebooks
├── Dockerfile                  # multi-stage image (training + lean serving by default)
├── .github/workflows/          # ci.yml, docker.yml, and OIDC/WIF deploy.yml (when cloud_provider != none)
└── pyproject.toml              # dependencies, [training] extras, ruff, mypy, pytest config
```

### Configuration Files

| File | Tracked in git | Purpose |
|---|---|---|
| `.env` *(copied from `.env.sample`)* | No (git-ignored) | Runtime & environment settings validated by `params.py` (`pydantic-settings`): `DATA_SOURCE`, `LOCAL_DATA_FILE`, `DUCKDB_DATA_URI` / `DUCKDB_QUERY`, `MODEL_TARGET`, cloud buckets/regions/endpoints, MLflow URI, `MODEL_RELOAD_TOKEN`, logging & prediction audit flags |
| `config/train.yaml` | Yes | Versioned ML parameters evolving with code: `data.split_ratio`, `data.random_state`, `model.alpha`, and `evaluation.mae_threshold` |
| `infra/terraform/terraform.tfvars` *(copied from `terraform.tfvars.example`, when `cloud_provider != none`)* | No (git-ignored) | Cloud IaC parameters for `make tf_plan` / `make tf_apply`: project/subscription/region, storage & container registry names, API sizing, and `enable_sql_warehouse` (`false` by default) |
| `prefect.yaml` *(when `prefect` is selected)* | Yes | Prefect 3 deployment manifest (cron schedule, timezone, work pool, flow parameters) registered with `make prefect_deploy` |
| `.python-version` & `pyproject.toml` | Yes | Pinned Python version for `uv`, runtime vs `[training]` optional extras, and `ruff` / `mypy` / `pytest` configuration |

- **Local run**: `cp .env.sample .env` (empty defaults run out of the box with `DATA_SOURCE=demo` and `MODEL_TARGET=local`) and adjust `config/train.yaml` if needed.
- **Cloud infrastructure** *(when `cloud_provider != none`)*: `cp infra/terraform/terraform.tfvars.example infra/terraform/terraform.tfvars`, fill in your cloud identifiers, then run `make tf_init`, `make tf_plan`, `make tf_apply` (append `TF_VAR_enable_sql_warehouse=true` only if you want BigQuery / Athena / Synapse Serverless).
- **Automated deployment**: configure your cloud OIDC/WIF secrets and repository variables for `.github/workflows/deploy.yml` as documented in the generated project's `README.md`.

### Makefile Commands

Generated projects ship modular `make/*.mk` files matching your answers. Run `make help` inside a generated project to list the exact targets available.

| File | Included when | Main targets |
|---|---|---|
| `Makefile` | Always | `help`, `local_setup` (`make/local.mk`), `init_data_folders`, `reinstall_package`, `clean` |
| `make/pipeline.mk` | Always (+ `prefect`) | `run_preprocess`, `run_train`, `run_evaluate`, `run_pred`, `run_pipeline`, `run_local_api`; `run_workflow`, `prefect_deploy` (if `prefect`) |
| `make/tests.mk` | Always (+ any cloud) | `lint`, `lint_fix`, `format`, `typecheck`, `test_all`, `test_infrastructure`, `test_api_local`, `test_api_docker`; `test_api_cloud` (if `cloud_provider != none`) |
| `make/docker.mk` | Always | `docker_build_local`, `docker_run_local` |
| `make/github.mk` | Always | `gh_auth_https`, `gh_auth_ssh`, `gh_pr_create`, `gh_pr_toreview`, `gh_pr_wip`, `gh_pr_ls` |
| `make/monitoring.mk` | `monitoring` selected | `run_drift_report` |
| `make/terraform.mk` | `cloud_provider != none` | `tf_init`, `tf_plan`, `tf_apply`, `tf_destroy` |
| `make/gcp.mk`, `bigquery.mk`, `artifact_registry.mk`, `cloudrun.mk` | `cloud_provider = gcp` | `gcp_project_list`, `gcs_*`, `iam_setup_service_account`, `bigquery_*`, `artifact_registry_*`, `cloudrun_*` |
| `make/aws.mk`, `athena.mk`, `ecr.mk`, `apprunner.mk` | `cloud_provider = aws` | `aws_whoami`, `s3_*`, `athena_*`, `ecr_*`, `apprunner_*`, `ecs_train_run` |
| `make/azure.mk`, `synapse.mk`, `acr.mk`, `container_apps.mk` | `cloud_provider = azure` | `azure_whoami`, `azure_create_rg`, `azure_create_storage`, `azure_delete_rg`, `synapse_*`, `acr_*`, `aca_*` |

### Updating from the Template

To pull upstream improvements from this template into an existing project:

```bash
copier update
```

Four user-owned files are listed under `_skip_if_exists` and are never overwritten after initial generation: `.gitignore`, `README.md`, `notebooks/*.ipynb`, and `LICENSE`.

## Contributing & Testing the Template

This repository holds only the template and its validation harness:

- `copier.yml` & `copier/` — template settings, post-copy messages, questions, and derived flags
- `template/` — Jinja templates and static files copied into generated projects
- `tests/` — template test suite using `pytest-copie`
- `.github/workflows/ci.yml` — full validation pipeline

Run the template test suite locally:

```bash
uv sync
uv run pytest
```

On every push to `main`, GitHub Actions runs **10 validation jobs** covering:
- All **32 combinations** of `cloud_provider × modules` (`ruff check`, `ruff format --check`, file inclusion/exclusion, `README` target consistency, hostile-character escaping).
- `terraform fmt -check`, `terraform init -backend=false`, `terraform validate` (GCP, AWS, Azure) and `actionlint` on all generated workflows.
- Lean `Dockerfile` serving build + Trivy scan + verification that `ml_logic.data` imports without `[training]` extras.
- End-to-end SDK + DuckDB SQL-on-Parquet + `--target training` Docker + serving API tests against real local cloud emulators:
  - **GCP**: `fsouza/fake-gcs-server` (`gcs` + `gs://` via `gcsfs`)
  - **AWS**: `@mock_aws` & `moto_server` (`s3` + `s3://` via `httpfs`)
  - **Azure**: `mcr.microsoft.com/azure-storage/azurite` (`azure_blob` + `az://` via `azure`)

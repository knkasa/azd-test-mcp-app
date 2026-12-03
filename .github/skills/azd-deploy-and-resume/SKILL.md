---
name: azd-deploy-and-resume
description: Deploy or safely resume this repository's Benefit Search web app using Azure Developer CLI (azd). Use for first-time root deployment, infrastructure and application updates, or recovery from a failed or partial deployment using resolved configuration, locally or through GitHub Actions.
---

# AZD deploy and resume

## Scope and source of truth

Use the existing root orchestrator, not a new deployment implementation. Adding,
reviewing, or explaining this skill is not authorization to deploy.

The root route deploys Benefit Search with CSV -> SQLite -> MCP runtime search.
It provisions or retains Foundry, chat/embedding models, Search, Storage, and
existing roles, but performs no PDF upload, Search indexing, or Content
Understanding processing. Retained resources and remote builds can incur charges
even without inference.

Read the relevant implementation before executing:

- [deploy.ps1](../../../scripts/deploy.ps1): preflight and the single provision/deploy sequence.
- [deploy-config.ps1](../../../scripts/deploy-config.ps1) and [deploy.json](../../../config/deploy.json): configuration schema, naming, and resolved retry inputs.
- [common.ps1](../../../scripts/common.ps1): CLI wrappers, authentication, target checks, live-image recovery, and Windows Bicep handling.
- [setup-deployment.ps1](../../../scripts/setup-deployment.ps1) and [requirements-deployment.txt](../../../scripts/requirements-deployment.txt): deployment-only Python setup.
- [azure.yaml](../../../azure.yaml), [main.bicep](../../../infra/main.bicep), and [main.parameters.json](../../../infra/main.parameters.json): remote builds and infrastructure handoff.
- [health-checks.ps1](../../../scripts/health-checks.ps1): final readiness checks.
- [deploy-rag.yml](../../workflows/deploy-rag.yml) and the [current Actions guide](../../workflows/README.md): manual deployment, OIDC, and retry artifacts.
- [deployment guide](../../../docs/deployment.en.md) and [Basic authentication guide](../../../docs/basic-auth.en.md): operator procedures and migration details.

Prefer the current scripts and workflow definition when older documentation
conflicts with them. In particular, the current Actions workflow requires
`DIAGNOSTICS_AUTH` and explicitly enables diagnostics; local root deployment
enables it only when the process settings explicitly request it.

Do not use this skill for application-only releases, dedicated preview deployment,
document ingestion, or deletion. Those are separate workflows.

## 1. Decide whether this is new deployment or same-target recovery

Before any mutation, establish the selected route (local or Actions), configuration
path, and whether the operator wants a new target or an existing target. Confirm
the subscription, region, model/version/SKU/capacity, costs, and any provider
registration or unowned-resource-group approval.

- **New target:** the shared configuration uses `AutoGenerateNames: true`.
  Each invocation with omitted names requests a new environment/resource group.
- **Existing target or partial failure:** use the exact printed resolved JSON path
  or the original run's resolved artifact. Preserve concrete target names,
  subscription, region, `DeploymentId`, and original Basic credentials.
  Keep `AutoGenerateNames: false` and `ResolvedConfiguration: true`.
- Do not validate a new auto-naming file by calling `Read-DeploymentConfig`
  separately: it generates names. Inspect the JSON without invoking that helper
  and let the deployment orchestrator resolve names once.
- Missing or expired retry configuration is a stop condition, not permission to
  rerun the shared auto-naming file. Recover an approved concrete configuration;
  never guess names or fall back to a new target.
- For old PDF resolved files, obtain approval for a migration copy. Preserve the
  target, models, and approvals; disable PDF/container settings and remove CU model
  keys, including uppercase aliases. Do not edit the original artifact or assume
  the workflow migrates it.

## 2. Check prerequisites and configuration

For local deployment, prerequisites must already be prepared:

- PowerShell 7+, Python 3.12 with a working virtual environment and deployment SDK
  dependencies, Azure CLI with the Container Apps extension, azd satisfying
  `azure.yaml`'s `requiredVersions`, and an existing Bicep compiler.
- Node.js 22.13+ and installed frontend dependencies are needed only for local
  credential hashing, not for remote builds with supplied or retained hashes.
- Both `az` and `azd` must be authenticated to the same principal/tenant and target
  subscription. Required deployment, resource-write, role-assignment, directory
  lookup, and remote-build permissions must be approved. Contributor alone does
  not grant all RBAC assignment permissions.

When deployment SDK dependencies are missing, obtain approval before setup:

```powershell
pwsh -NoProfile -File .\scripts\setup-deployment.ps1
```

Setup uses the active virtual environment or creates/reuses the root `.venv`;
it does not install Python or sign in. Never replace a broken environment, change
global Python packages, or install development dependencies merely to deploy.

Review configuration without exposing credentials:

- `ModelsVerified: true` acknowledges the operator's model/quota/cost review.
  The script checks exact catalog availability; never substitute a model/version
  or claim that this establishes quota.
- `RegisterProviders` and `AllowExistingResourceGroup` are explicit approvals,
  not flags to enable automatically to overcome a failure.
- `containerMaxReplicas` must be `1`; `containerMinReplicas` must be `0` or `1`
  because conversation state is process-local. Do not bypass this check or
  silently correct a retained maximum of `2`.
- `ProvisionPageContainer` and `pdfPreviewEnabled` must be false or omitted.
  CU model settings must be absent or empty; no ingestion mode flag is needed.
- Unknown keys, duplicate aliases, secret fields, conflicting target pins, and
  mismatched ownership are stop conditions. Never remove tags or `RAG_TARGET_*`
  settings to force deployment.

## 3. Prepare credentials without exposing them

Never request passwords or hashes in chat, print them, or put them in JSON,
resolved files, azd settings, logs, or artifacts.

For a new deployment, use a securely injected process
`FRONTEND_BASIC_AUTH_SECRET` or have the operator run the masked initializer
manually in their terminal:

```powershell
. .\scripts\common.ps1
Initialize-FrontendBasicAuth
```

The initializer needs Node/frontend dependencies and sets the hash only in that
terminal process. Run deployment from the same terminal so its child process
inherits the hash. Passwords require at least 16 characters, at most 72 UTF-8 bytes,
and no control characters.

For retries, omit `-Username` and `-Password` to retain the supplied process hash
or recover the existing ACA Secret in memory. If the first attempt failed before
storing a Secret, securely supply the original credentials again. Retrieval
failure must not trigger regeneration. Explicitly changing credentials can rotate
Basic authentication and requires separate operator intent.

Do not run the masked interactive initializer through a noninteractive agent
shell or include plaintext credentials in generated commands.

## 4. Execute the approved route once

### Local root deployment

Run from the repository root after approval and credential preparation:

```powershell
pwsh -NoProfile -File .\scripts\deploy.ps1 -ConfigFile .\config\deploy.json
```

For same-target recovery, replace the placeholder with the exact resolved path
before executing:

```powershell
pwsh -NoProfile -File .\scripts\deploy.ps1 -ConfigFile '<exact resolved JSON path>'
```

Use `-ConfigFile`, not legacy interactive `-ConfigPath`. The orchestrator checks
targets and permissions, recovers serving images/ports from Azure, saves a
non-secret resolved configuration before provisioning, runs `azd provision` once,
then `azd deploy --all`, and finally checks readiness.

Do not add `azd up`, duplicate hooks, standalone provision/deploy calls, local
Docker builds, independent ACR builds, PDF utilities, resource deletion, or
unapproved network/authentication changes. The Windows Bicep workaround copies
only an existing compiler to a verified safe path; do not replace it with global
configuration changes or automatic downloads.

### Existing manual GitHub Actions workflow

Use **Deploy Benefit Search** in the existing workflow:

- New target: leave `resolved_config_run_id` blank and
  `resolved_config_run_attempt` at `1`.
- Same target: supply the original workflow run ID and the attempt that saved
  `rag-resolved-<run_id>-<run_attempt>`, and select the same branch/tag name.
  A simple "Re-run" of the auto-naming configuration does not preserve the target.
- The producer must be a completed manual run of the same workflow, repository,
  and ref. A failed conclusion is acceptable if the attempt completed and saved
  the artifact. The retry artifact must contain exactly one regular JSON file
  with resolved names and the required boolean markers.
- Keep existing repository secrets and federation. The workflow prepares its
  tools and deployment SDKs, authenticates Azure CLI and azd separately using
  OIDC, renews Azure CLI credentials at wrapped operation boundaries, and
  serializes deployments without canceling an in-progress mutation.
- Do not bypass producer checks, add client secrets/PATs, export credential
  caches, weaken concurrency, or fall back to new deployment after retry failure.

## 5. Verify and report the actual outcome

Successful deployment requires the orchestrator's readiness check to pass:
latest-ready application revisions, real images, backend probes on port 8000
(`/ready` for SQLite readiness and `/health` for liveness/startup), expected
Foundry/model/MI/CSV/DB settings, frontend HTTPS `/health`, and Basic-auth 401
challenges on protected paths. Do not test unsupported frontend `/api/ready`.

Readiness does not establish successful model inference or effective model RBAC.
Authenticated Japanese-chat acceptance is a separate approved, billable manual
test; do not run it automatically or report it as covered by health checks.

On failure, stop and preserve the resolved configuration, run ID/attempt, and
current resources. Diagnose the failed stage using masked failure details; review
logs privately before sharing. Terminal authentication failures are not warm-up
or RBAC-propagation retries. No automatic rollback, credential regeneration, or
cleanup is allowed.

Report the target, resolved configuration path or artifact/run reference, failed
stage or readiness result, and any outstanding functional acceptance. Never claim
deployment succeeded based solely on syntax or offline tests.

For changes to deployment scripts, use [validate.ps1](../../../scripts/validate.ps1)
and the focused [configuration](../../../scripts/tests/deploy-config.tests.ps1),
[readiness](../../../scripts/tests/shopping-health.tests.ps1), and
[OIDC/workflow](../../../scripts/tests/workflow-oidc.tests.ps1) tests.
Use `-ScriptsOnly -SyntaxOnly` for read-only parsing; `-ScriptsOnly` also runs
offline script tests with preinstalled tooling and is not live deployment evidence.

# Retail Store Application

This repository owns the application layer of the retail-store environment:
test, build, push, deploy and undeploy of the retail store on the EKS cluster
created by `retail-store-infra`. Every job that touches the cluster runs on the
ephemeral ARC runners installed by that repository.

It does not schedule anything. `retail-store-orchestrator` dispatches these
workflows in order and waits for each one to finish.

## Three-repository architecture

| Repository | Responsibility |
|---|---|
| `retail-store-orchestrator` | Weekday schedule, cross-repository dispatch and result monitoring |
| `retail-store-infra` | Terraform, EKS Auto Mode, ARC install/uninstall, lifecycle state |
| `retail-store-app` | Application test/build/push/deploy, smoke test and undeploy |

## Workflows

| Workflow | Trigger | Purpose |
|---|---|---|
| `arc-smoke.yml` | Orchestrator (create) | Proves an ARC runner can start and reach EKS |
| `deploy.yml` | Orchestrator (create) | Tests, builds and pushes images to ECR, deploys the Helm chart, smoke-tests the UI |
| `undeploy.yml` | Orchestrator (destroy) | Removes Helm releases, load balancers and volumes from the application namespace; skips when the cluster is absent |
| `validate-automation.yml` | Push / pull request | ShellCheck and Actionlint for the workflows and script |

`deploy.yml` only runs when the lifecycle state parameter is `ARC_READY`,
`DEPLOYING` or `ONLINE`. `retail-store-infra` sets it to `ARC_READY` after ARC is
installed.

## Layout

```text
src/ui, src/catalog, src/cart, src/orders, src/checkout   application components
src/app/chart                                             umbrella Helm chart
src/misc/style                                            Checkstyle rules used by the Java poms
src/recommendations/openapi.yml                           API used by the UI client code
scripts/cleanup-workloads.sh                              namespace cleanup for undeploy.yml
```

## Required `dev` environment

Secrets: `APP_AWS_ACCESS_KEY_ID`, `APP_AWS_SECRET_ACCESS_KEY`

Variables: `AWS_REGION`, `AWS_ACCOUNT_ID`, `PROJECT_NAME`, `CLUSTER_NAME`,
`APP_NAMESPACE`, `STATE_PARAMETER`, `ARC_RUNNER_NAME`

## Source

The application code comes from
[aws-containers/retail-store-sample-app](https://github.com/aws-containers/retail-store-sample-app)
(MIT-0, see `LICENSE`). Its own release, E2E, OSS and publishing tooling has
been removed because this repository only deploys the application.

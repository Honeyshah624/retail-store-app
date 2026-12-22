#!/usr/bin/env bash
# Purpose: Remove application-owned resources before ARC and EKS destruction.
# Called by: .github/workflows/undeploy.yml on an ephemeral ARC runner.
# The application IAM identity is namespace-scoped, so this script empties the
# namespace. The infrastructure workflow verifies it and deletes the namespace.
set -euo pipefail

: "${APP_NAMESPACE:?APP_NAMESPACE is required}"
cleanup_timeout="${CLEANUP_TIMEOUT_SECONDS:-900}"

if ! kubectl get namespace "$APP_NAMESPACE" >/dev/null 2>&1; then
  echo "Application namespace is already absent: $APP_NAMESPACE"
  exit 0
fi

kubectl -n "$APP_NAMESPACE" delete ingress --all \
  --ignore-not-found --wait=true --timeout="${cleanup_timeout}s"

while IFS= read -r service; do
  [[ -n "$service" ]] || continue
  kubectl -n "$APP_NAMESPACE" delete service "$service" \
    --wait=true --timeout="${cleanup_timeout}s"
done < <(
  kubectl -n "$APP_NAMESPACE" get service -o json |
    jq -r '.items[] | select(.spec.type == "LoadBalancer") | .metadata.name'
)

while IFS= read -r release; do
  [[ -n "$release" ]] || continue
  helm uninstall "$release" --namespace "$APP_NAMESPACE" \
    --wait --timeout 10m
done < <(helm list --namespace "$APP_NAMESPACE" --short)

kubectl -n "$APP_NAMESPACE" delete pvc --all \
  --ignore-not-found --wait=true --timeout="${cleanup_timeout}s"

remaining="$(
  kubectl -n "$APP_NAMESPACE" get \
    deployment,statefulset,daemonset,job,cronjob,ingress,pvc \
    --ignore-not-found --output=name
  2>/dev/null || true
)"

if [[ -n "$remaining" ]]; then
  echo "Application resources remain after cleanup:" >&2
  echo "$remaining" >&2
  exit 1
fi

echo "Application workloads, Helm releases, load balancers, and claims removed."

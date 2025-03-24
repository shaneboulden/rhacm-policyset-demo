# Cleans up secrets in RHACS
#!/bin/bash

# Define an array of secret name prefixes to delete
local_secret_prefixes=(
  "admission-control-dockercfg" \
  "admission-control-tls" \
  "central-db-dockercfg" \
  "central-db-password" \
  "central-db-tls" \
  "central-dockercfg" \
  "central-htpasswd" \
  "central-monitoring-tls" \
  "central-tls" \
  "collector-tls" \
  "collector-dockercfg" \
  "collector-tls" \
  "config-controller-dockercfg" \
  "create-cluster-init-dockercfg" \
  "helm-cluster-config" \
  "scanner-db-password" \
  "scanner-db-tls" \
  "scanner-dockercfg" \
  "scanner-tls" \
  "sensor-dockercfg" \
  "sensor-monitoring-tls" \
  "sensor-tls" \
  "service-ca" \
  "sh.helm.release.v1.stackrox-central-services.v1" \
  "sh.helm.release.v1.stackrox-secured-cluster-services.v1" \
  "sh.helm.release.v1.stackrox-secured-cluster-services.v2" \
  "sh.helm.release.v1.stackrox-secured-cluster-services.v3" \
)

hub_secrets=(
  "admission-control-tls"
  "collector-tls"
  "sensor-tls"
)

# Specify the OpenShift namespace
namespace="stackrox"
echo "----------------------------------------------------------"
echo "                 Starting policy cleanup"
echo "----------------------------------------------------------"

kustomize build --enable-alpha-plugins  | oc delete -f -

echo "----------------------------------------------------------"
echo "                 Starting RHACS cleanup"
echo "----------------------------------------------------------"

oc delete central/stackrox-central-services -n $namespace
oc delete securedcluster/stackrox-secured-cluster-services -n $namespace
oc delete pvc/central-db -n $namespace

echo "----------------------------------------------------------"
echo "               Starting local secrets cleanup"
echo "----------------------------------------------------------"

# Loop through each secret prefix and delete matching secrets
for prefix in "${local_secret_prefixes[@]}"; do
  echo "Searching for secrets with prefix: $prefix in namespace: $namespace"

  # Get all secrets matching the prefix using oc get secrets and grep
  matching_secrets=$(oc get secrets -n "$namespace" --no-headers -o custom-columns=":metadata.name" | grep "^$prefix")

  # Check if any secrets match
  if [ -z "$matching_secrets" ]; then
    echo "No secrets found with prefix: $prefix"
  else
    # Loop through each matching secret and delete it
    for secret in $matching_secrets; do
      echo "Deleting secret: $secret from namespace: $namespace"
      oc delete secret "$secret" -n "$namespace"

      # Check if the deletion was successful
      if [ $? -eq 0 ]; then
        echo "Successfully deleted secret: $secret"
      else
        echo "Failed to delete secret: $secret"
      fi
    done
  fi
done

echo "Local secret deletion process completed."

echo "----------------------------------------------------------"
echo "               Starting hub secrets cleanup               "
echo "----------------------------------------------------------"

namespace="policies"
for secret in "${hub_secrets[@]}"; do
  echo "Deleting secret: $secret from namespace: $namespace"
  oc delete secret "$secret" -n "$namespace"
done
echo "Hub secret deletion process completed."

echo "----------------------------------------------------------"
echo "               Starting GitOps cleanup               "
echo "----------------------------------------------------------"

echo "deleting rhacs-policies application set"
oc delete applicationset/rhacs-policies -n openshift-gitops
echo "GitOps clean up process completed."

echo "All clean-up operations performed successfully"
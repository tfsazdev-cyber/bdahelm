#!/bin/bash
# ══════════════════════════════════════════════════════════════════
#  BDA Portal — Create Kubernetes Secrets
#  Run this ONCE before helm install
#  Secrets are stored in Kubernetes — never in Git or values.yaml
# ══════════════════════════════════════════════════════════════════
set -e

NAMESPACE=${1:-default}
SECRET_NAME="bda-app-secrets"

echo "Creating BDA secrets in namespace: $NAMESPACE"

# Check if secret already exists
if kubectl get secret $SECRET_NAME -n $NAMESPACE &>/dev/null; then
  echo "Secret '$SECRET_NAME' already exists."
  read -p "Do you want to recreate it? (y/n): " confirm
  if [ "$confirm" != "y" ]; then
    echo "Skipping secret creation."
    exit 0
  fi
  kubectl delete secret $SECRET_NAME -n $NAMESPACE
fi

# Generate JWT secret automatically
JWT_SECRET=$(openssl rand -hex 32)
echo "Generated JWT secret: ${JWT_SECRET:0:10}..."

# Prompt for DB password
read -s -p "Enter PostgreSQL password: " DB_PASSWORD
echo ""
read -s -p "Confirm PostgreSQL password: " DB_PASSWORD_CONFIRM
echo ""

if [ "$DB_PASSWORD" != "$DB_PASSWORD_CONFIRM" ]; then
  echo "Passwords do not match!"
  exit 1
fi

# Create the secret
kubectl create secret generic $SECRET_NAME \
  --from-literal=db-password="$DB_PASSWORD" \
  --from-literal=jwt-secret="$JWT_SECRET" \
  --namespace="$NAMESPACE"

echo ""
echo "Secret '$SECRET_NAME' created successfully!"
echo ""
echo "Verify with:"
echo "  kubectl get secret $SECRET_NAME -n $NAMESPACE"
echo ""
echo "Now run:"
echo "  helm upgrade --install bda-app ./bda-helm --namespace $NAMESPACE"

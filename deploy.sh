#!/bin/bash
# ══════════════════════════════════════════════════════════════════
#  BDA Portal — Complete Deploy Script
#  Usage: ./deploy.sh [namespace]
#  Default namespace: default
# ══════════════════════════════════════════════════════════════════
set -e

NAMESPACE=${1:-default}
RELEASE_NAME="bda-app"

echo "======================================================"
echo " BDA Portal — Deploying"
echo " Namespace : $NAMESPACE"
echo " Release   : $RELEASE_NAME"
echo "======================================================"

# Step 1: Create secrets if they don't exist
if ! kubectl get secret bda-app-secrets -n $NAMESPACE &>/dev/null; then
  echo ""
  echo "Step 1: Creating secrets..."
  bash create-secrets.sh $NAMESPACE
else
  echo "Step 1: Secrets already exist. Skipping."
fi

# Step 2: Deploy with Helm
echo ""
echo "Step 2: Deploying with Helm..."
helm upgrade --install $RELEASE_NAME . \
  --namespace $NAMESPACE \
  --values values.yaml \
  --wait \
  --timeout 5m

# Step 3: Wait for all pods
echo ""
echo "Step 3: Waiting for pods..."
kubectl rollout status deployment/$RELEASE_NAME-database -n $NAMESPACE --timeout=120s
kubectl rollout status deployment/$RELEASE_NAME-backend  -n $NAMESPACE --timeout=120s
kubectl rollout status deployment/$RELEASE_NAME-frontend -n $NAMESPACE --timeout=120s

# Step 4: Show status
echo ""
echo "======================================================"
echo " DEPLOYMENT COMPLETE!"
echo "======================================================"
kubectl get pods -n $NAMESPACE -l "app.kubernetes.io/instance=$RELEASE_NAME" 2>/dev/null || \
kubectl get pods -n $NAMESPACE | grep bda-app
echo ""
kubectl get svc -n $NAMESPACE | grep bda-app
echo ""

# Step 5: Get access URL
EXTERNAL_IP=$(kubectl get svc ${RELEASE_NAME}-frontend -n $NAMESPACE \
  -o jsonpath='{.status.loadBalancer.ingress[0].hostname}' 2>/dev/null || \
  kubectl get svc ${RELEASE_NAME}-frontend -n $NAMESPACE \
  -o jsonpath='{.status.loadBalancer.ingress[0].ip}' 2>/dev/null)

if [ -n "$EXTERNAL_IP" ]; then
  echo "App URL: http://$EXTERNAL_IP"
else
  NODE_PORT=$(kubectl get svc ${RELEASE_NAME}-frontend -n $NAMESPACE \
    -o jsonpath='{.spec.ports[0].nodePort}' 2>/dev/null || echo "")
  if [ -n "$NODE_PORT" ]; then
    echo "App URL: http://localhost:$NODE_PORT"
  fi
fi

echo ""
echo "Default login:"
echo "  Email:    admin@bda.com"
echo "  Password: Admin@123"
echo "======================================================"

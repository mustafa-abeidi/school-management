#!/bin/bash
set -e

IMAGE="${1:-mustafauc/web-project:latest}"
export KUBECONFIG=/root/.kube/config

echo "=== 1. Verify Cluster Connectivity ==="
kubectl cluster-info
kubectl get nodes

echo "=== 2. Deploy or Update Application ($IMAGE) ==="
if ! kubectl get deployment school-app >/dev/null 2>&1; then
  kubectl create deployment school-app --image="$IMAGE"
else
  kubectl set image deployment/school-app "*=$IMAGE"
fi

echo "=== 3. Expose Deployment as NodePort ==="
if ! kubectl get service school-app >/dev/null 2>&1; then
  kubectl expose deployment school-app --type=NodePort --port=80
fi

echo "=== 4. Scale to 3 Replicas ==="
kubectl scale deployment school-app --replicas=3
kubectl rollout status deployment/school-app --timeout=120s

echo "=== 5. Kubernetes Verification ==="
kubectl get pods,deployments,services

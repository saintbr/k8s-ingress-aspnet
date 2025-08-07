#!/bin/bash

set -e

DOMAIN="kantar.local"
NAMESPACE="kantar"
SECRET_NAME="$DOMAIN.tls"
RELEASE_NAME="nginx-ingress"

kubectl get ns $NAMESPACE >/dev/null 2>&1 || kubectl create ns $NAMESPACE

command -v mkcert >/dev/null || brew install mkcert
mkcert -install

mkcert $DOMAIN

kubectl delete secret $SECRET_NAME -n $NAMESPACE --ignore-not-found
kubectl create secret tls $SECRET_NAME --cert=${DOMAIN}.pem --key=${DOMAIN}-key.pem -n $NAMESPACE

helm repo add ingress-nginx https://kubernetes.github.io/ingress-nginx
helm repo update

helm uninstall $RELEASE_NAME -n default || true

helm install $RELEASE_NAME ingress-nginx/ingress-nginx --namespace default --values nginx-controller-values.yaml

kubectl apply -f deployment.yaml
kubectl apply -f service.yaml
kubectl apply -f ingress.yaml

HOSTS_ENTRY="127.0.0.1 $DOMAIN"

if ! grep -q "$HOSTS_ENTRY" /etc/hosts; then
  echo "$HOSTS_ENTRY" | sudo tee -a /etc/hosts
fi

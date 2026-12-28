#!/usr/bin/env bash
set -euo pipefail
cd "$(dirname "$0")"
account=${1:?Specify AWS account ID}
tag=${2:-a944d02efe4ad58e41aae59dd9a1a578e1c1ad63}
[[ $account =~ ^[0-9]{12}$ && $tag =~ ^[a-zA-Z0-9_][a-zA-Z0-9_.-]{0,127}$ ]] || { echo 'Invalid account ID or image tag' >&2; exit 1; }
for f in 00-config.yaml redis.yaml cart.yaml checkout.yaml currency.yaml frontend.yaml payment.yaml product-catalog.yaml quote.yaml shipping.yaml; do
  echo '---'
  sed "s|ECR_REGISTRY/|$account.dkr.ecr.ap-south-1.amazonaws.com/|g;s|:IMAGE_TAG|:$tag|g" "$f"
done

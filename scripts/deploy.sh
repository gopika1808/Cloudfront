#!/usr/bin/env bash
# Create or update the infrastructure, then upload the website.
source "$(dirname "$0")/common.sh"

echo "==> Deploying stack '$STACK_NAME' in $REGION (first run takes several minutes)"
overrides=()
[[ -n "${PRICE_CLASS:-}" ]] && overrides+=("PriceClass=$PRICE_CLASS")
[[ -n "${DOMAIN_NAME:-}" ]] && overrides+=("DomainName=$DOMAIN_NAME")
[[ -n "${CERT_ARN:-}" ]] && overrides+=("AcmCertificateArn=$CERT_ARN")

aws cloudformation deploy \
  --template-file "$ROOT/infra/template.yaml" \
  --stack-name "$STACK_NAME" --region "$REGION" \
  --no-fail-on-empty-changeset \
  ${overrides[@]+--parameter-overrides "${overrides[@]}"}

"$ROOT/scripts/publish.sh"

#!/usr/bin/env bash
# Shared settings. Override with environment variables, e.g. STACK_NAME=demo ./scripts/deploy.sh
set -euo pipefail
STACK_NAME="${STACK_NAME:-fast-static-site}"
REGION="${AWS_REGION:-ap-south-1}"
ROOT="$(cd "$(dirname "${BASH_SOURCE[0]}")/.." && pwd)"

output() {
  aws cloudformation describe-stacks --stack-name "$STACK_NAME" --region "$REGION" \
    --query "Stacks[0].Outputs[?OutputKey=='$1'].OutputValue" --output text
}

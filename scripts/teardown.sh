#!/usr/bin/env bash
# Delete everything this project created.
source "$(dirname "$0")/common.sh"
BUCKET="$(output BucketName)"
read -rp "Delete stack '$STACK_NAME' and all files in '$BUCKET'? Type yes: " ok
[[ "$ok" == "yes" ]] || { echo "Cancelled"; exit 0; }
aws s3 rm "s3://$BUCKET" --recursive --region "$REGION"
aws cloudformation delete-stack --stack-name "$STACK_NAME" --region "$REGION"
aws cloudformation wait stack-delete-complete --stack-name "$STACK_NAME" --region "$REGION"
echo "Deleted"

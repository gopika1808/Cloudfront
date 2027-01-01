#!/usr/bin/env bash
# Upload site/ with the right Cache-Control headers and invalidate the edge cache.
source "$(dirname "$0")/common.sh"
BUCKET="$(output BucketName)"
DIST_ID="$(output DistributionId)"

echo "==> Uploading assets (cached 1 year)"
aws s3 sync "$ROOT/site/assets" "s3://$BUCKET/assets" --region "$REGION" \
  --cache-control "public, max-age=31536000, immutable"

echo "==> Uploading pages (browser revalidates, edge keeps 5 minutes)"
# cp, not sync, so the header is always re-applied
aws s3 cp "$ROOT/site" "s3://$BUCKET" --recursive --region "$REGION" \
  --exclude "assets/*" \
  --cache-control "public, max-age=0, s-maxage=300, must-revalidate"

echo "==> Invalidating CloudFront cache"
aws cloudfront create-invalidation --distribution-id "$DIST_ID" --paths "/*" >/dev/null

echo "Done: $(output WebsiteURL)"

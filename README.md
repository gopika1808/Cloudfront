# Secure & Fast Website: S3 + CloudFront

A static site in a **private** S3 bucket, delivered over HTTPS by Amazon CloudFront using
**Origin Access Control (OAC)**.

```mermaid
flowchart LR
  U[Visitor] -- HTTPS --> E[CloudFront edge location]
  E -- cache hit --> U
  E -- "cache miss, SigV4-signed by OAC" --> S[(Private S3 bucket)]
```

## Layout
| Path | Purpose |
|---|---|
| `infra/template.yaml` | Bucket, bucket policy, OAC, distribution, cache and header policies, URL rewrite |
| `site/` | The website |
| `scripts/deploy.sh` | Create or update the stack, then publish |
| `scripts/publish.sh` | Publish content changes only |
| `scripts/test.sh` | Verify the live site |
| `scripts/teardown.sh` | Delete everything |

## Deploy

**Easiest: AWS CloudShell** (nothing to install). Sign in to the AWS console, pick
Asia Pacific (Mumbai), open CloudShell, upload the zip (Actions > Upload file), then:

```bash
unzip s3-cloudfront-site.zip && cd s3-cloudfront-site
bash scripts/deploy.sh
bash scripts/test.sh
```

**From your own machine:** install AWS CLI v2, run `aws configure`, then run the same scripts
in a Bash shell (Linux, macOS, or WSL / Git Bash on Windows).

Your account needs permission to manage CloudFormation, S3 and CloudFront.
Set `STACK_NAME` or `AWS_REGION` to change the defaults (`fast-static-site`, `ap-south-1`).

## Security
- All S3 Block Public Access settings are on; S3 static website hosting is **not** used.
- Only this distribution can read objects (`AWS:SourceArn` condition).
- Plain HTTP is redirected to HTTPS; HSTS, CSP and other security headers are added.
- Objects are encrypted at rest with SSE-S3. With SSE-KMS you would also need a KMS key policy for CloudFront.

## Caching and TTL
| Content | Browser | Edge | Why |
|---|---|---|---|
| HTML | revalidates every time | 300 s | Releases appear quickly |
| `/assets/*` | 1 year, immutable | 1 year | File name changes when content changes |

CloudFront follows the object's `Cache-Control` header within the policy's Min/Max TTL.
`DefaultTTL` applies only when the object has no caching header.

**When you edit CSS or JS, rename it** (`styles.v1.css` to `styles.v2.css`), update the HTML,
then run `bash scripts/publish.sh`. An invalidation clears edge caches, not browser caches.

## TLS and custom domain
With the default `*.cloudfront.net` address, AWS fixes the security policy at `TLSv1`,
so older TLS versions are still accepted. To require TLS 1.2 or newer, use your own domain:

1. In ACM, **region us-east-1**, request a public certificate for e.g. `www.example.com` and validate it by DNS.
2. `DOMAIN_NAME=www.example.com CERT_ARN=arn:aws:acm:us-east-1:...:certificate/... bash scripts/deploy.sh`
3. Point DNS at the distribution domain (CNAME, or Route 53 A and AAAA alias records).

Pass `DOMAIN_NAME` and `CERT_ARN` on later deploys too (CloudFormation keeps earlier values if omitted).

## Experiments for learning
1. Run `curl -sI https://YOUR_DOMAIN/assets/styles.v1.css` twice: `x-cache` goes from Miss to Hit.
2. Watch the `age` header grow, then run `publish.sh` and see it reset.
3. `x-amz-cf-pop` names the edge location; its first three letters are an airport code.
4. Open the S3 object URL directly: you get 403.
5. Compare transfer size with and without `-H 'Accept-Encoding: br'`.

## Cost
A small demo normally costs very little, but check current S3 and CloudFront pricing and your
account's free-tier status. This template uses pay-as-you-go, not a CloudFront flat-rate plan.
Run `bash scripts/teardown.sh` when finished.

## Troubleshooting
| Symptom | Likely cause |
|---|---|
| Every page is 403/404 | Files not uploaded: run `publish.sh` |
| Old content shows | Asset not renamed, or invalidation still in progress |
| Certificate rejected | It is not in us-east-1, or not yet validated |
| Stack failed | CloudFormation console > Events, read the first failure |

# tools-sync

Configuration-driven CLI tool manager. Downloads tools from their official sources, uploads them as versioned artifacts to **JFrog Artifactory**, and optionally publishes them to an **S3 bucket**.

## Quick Start

```bash
# 1. Edit config.yaml with your tools, versions, and targets
vim config.yaml

# 2. Download all tools
./download.sh

# 3. Upload to Artifactory
export ARTIFACTORY_USER="your-user"
export ARTIFACTORY_TOKEN="your-token"
./upload.sh

# 4. (Optional) Publish to S3
./publish-s3.sh
```

### Using Docker

```bash
# Build the image
make docker-build

# Download tools (output goes to ./downloads/)
make docker-run

# Upload to Artifactory
ARTIFACTORY_USER=x ARTIFACTORY_TOKEN=y make docker-upload
```

---

## Architecture

```
tools-sync/
├── config.yaml           # Central configuration (camelCase YAML)
├── download.sh           # Download all tools (handles common logic)
├── upload.sh             # Upload to Artifactory
├── publish-s3.sh         # Publish to S3
├── Makefile              # Convenience targets
├── Dockerfile            # Container build
├── lib/
│   ├── common.sh         # Logging, platform detection, curl wrapper
│   ├── config.sh         # yq-based config reader
│   ├── artifactory.sh    # Artifactory REST API client
│   └── s3.sh             # S3 upload helpers
└── tools/                # One script per tool (20 total)
    ├── argocd.sh          # 3 lines — just sets TOOL_URL
    ├── kubectl.sh
    ├── helm.sh            # Sets TOOL_URL + TOOL_POST_CMD for extraction
    └── ...
```

See [`docs/diagrams.md`](docs/diagrams.md) for full Mermaid architecture and activity diagrams.

### How Tool Scripts Work

Each tool script is a minimal shell snippet that sets variables:

| Variable        | Required | Description                                               |
| --------------- | -------- | --------------------------------------------------------- |
| `TOOL_URL`      | ✅       | URL to download                                           |
| `TOOL_BINARY`   | ❌       | Output filename (defaults to tool name)                   |
| `TOOL_POST_CMD` | ❌       | Shell command to run after download (e.g. tar extraction) |

The calling `download.sh` handles: exists check, downloading, running post-commands, `chmod +x`, and logging.

**Example — simple binary (argocd.sh):**

```bash
#!/usr/bin/env bash
TOOL_URL="https://github.com/argoproj/argo-cd/releases/download/v${VERSION}/argocd-${OS}-${ARCH}"
```

**Example — tarball with extraction (helm.sh):**

```bash
#!/usr/bin/env bash
TOOL_URL="https://get.helm.sh/helm-v${VERSION}-${OS}-${ARCH}.tar.gz"
TOOL_POST_CMD="tar -xzf '${OUT_DIR}/helm.download' -C '${OUT_DIR}' --strip-components=1 '${OS}-${ARCH}/helm'"
```

---

## Configuration Reference

All settings live in `config.yaml` (camelCase keys). Override with `CONFIG_FILE` env var.

### Artifact Manager

```yaml
artifactManager:
  type: artifactory
  url: "https://artifactory.example.com/artifactory"
  repository: "cloud-engineering/tools/"
```

Credentials from environment variables:

- `ARTIFACTORY_USER` – username or API-key identity
- `ARTIFACTORY_TOKEN` – password or API token

### S3 Publishing

```yaml
s3:
  bucket: "debug-tools"
  region: "eu-west-1"
```

Credentials from the standard AWS credential chain.

### Download Settings

```yaml
downloadDir: "./downloads"

# Platform override (auto-detected if omitted)
# platform: "linux/amd64"
```

### Tools

```yaml
toolsVersions:
  kubectl: "1.32.1"
  helm: "3.17.0"
  terraform: "1.10.5"
```

---

## Supported Tools

| Tool           | Source                                                                        |
| -------------- | ----------------------------------------------------------------------------- |
| argocd         | [argoproj/argo-cd](https://github.com/argoproj/argo-cd)                       |
| eksctl         | [eksctl-io/eksctl](https://github.com/eksctl-io/eksctl)                       |
| kubectl        | [kubernetes/kubectl](https://dl.k8s.io)                                       |
| kubens         | [ahmetb/kubectx](https://github.com/ahmetb/kubectx)                           |
| istioctl       | [istio/istio](https://github.com/istio/istio)                                 |
| yq             | [mikefarah/yq](https://github.com/mikefarah/yq)                               |
| jq             | [jqlang/jq](https://github.com/jqlang/jq)                                     |
| awscli         | [AWS CLI v2](https://aws.amazon.com/cli/)                                     |
| vault          | [HashiCorp Vault](https://releases.hashicorp.com/vault/)                      |
| medusa         | [jonasvinther/medusa](https://github.com/jonasvinther/medusa)                 |
| jf             | [JFrog CLI](https://jfrog.com/getcli/)                                        |
| git            | [git-scm (source)](https://mirrors.edge.kernel.org/pub/software/scm/git/)     |
| k9s            | [derailed/k9s](https://github.com/derailed/k9s)                               |
| terraform      | [HashiCorp Terraform](https://releases.hashicorp.com/terraform/)              |
| terraform-docs | [terraform-docs](https://github.com/terraform-docs/terraform-docs)            |
| helm           | [Helm](https://get.helm.sh)                                                   |
| helm-docs      | [norwoodj/helm-docs](https://github.com/norwoodj/helm-docs)                   |
| crane          | [google/go-containerregistry](https://github.com/google/go-containerregistry) |
| podman         | [containers/podman](https://github.com/containers/podman)                     |
| roxctl         | [Red Hat ACS](https://mirror.openshift.com/pub/rhacs/)                        |

---

## Usage

### Download Specific Tools

```bash
./download.sh kubectl helm jq
```

### Use a Custom Config

```bash
CONFIG_FILE=production.yaml ./download.sh
# or
make download CONFIG=production.yaml
```

### Makefile Targets

| Target                   | Description                        |
| ------------------------ | ---------------------------------- |
| `make download`          | Download all tools                 |
| `make upload`            | Upload to Artifactory              |
| `make publish-s3`        | Publish to S3 (individual uploads) |
| `make publish-s3-sync`   | Publish to S3 (aws s3 sync)        |
| `make docker-build`      | Build Docker image                 |
| `make docker-run`        | Download tools in Docker           |
| `make docker-upload`     | Upload from Docker                 |
| `make docker-publish-s3` | Publish to S3 from Docker          |
| `make lint`              | Run ShellCheck on all scripts      |
| `make validate-config`   | Validate YAML config               |
| `make clean`             | Remove downloads directory         |

---

## Adding a New Tool

1. **Create** `tools/<toolname>.sh` — set `TOOL_URL` (and optionally `TOOL_POST_CMD`):

```bash
#!/usr/bin/env bash
# mytool – direct binary from GitHub releases
TOOL_URL="https://github.com/org/mytool/releases/download/v${VERSION}/mytool-${OS}-${ARCH}"
```

2. **Add** the tool to `config.yaml`:

```yaml
toolsVersions:
  mytool: "1.0.0"
```

3. **Run** `./download.sh mytool` to test.

> **Convention**: tool names in config may use hyphens (e.g. `terraform-docs`); the corresponding script file uses underscores (e.g. `tools/terraform_docs.sh`).

### Available Variables in Tool Scripts

| Variable   | Description                                |
| ---------- | ------------------------------------------ |
| `$VERSION` | Tool version from config                   |
| `$OS`      | Detected OS (`linux` or `darwin`)          |
| `$ARCH`    | Detected architecture (`amd64` or `arm64`) |
| `$OUT_DIR` | Output directory for this tool+version     |

---

## Prerequisites

| Dependency    | Purpose            | Required by                    |
| ------------- | ------------------ | ------------------------------ |
| `bash`        | Shell runtime      | All scripts                    |
| `curl`        | HTTP downloads     | `download.sh`                  |
| `tar`, `gzip` | Archive extraction | Most tool scripts              |
| `unzip`       | ZIP extraction     | `terraform`, `vault`, `awscli` |
| `yq`          | YAML parsing       | All scripts                    |
| `aws`         | S3 operations      | `publish-s3.sh`                |
| `shellcheck`  | Linting (optional) | `make lint`                    |

---

## CI/CD Integration

### GitHub Actions Example

```yaml
name: Sync Tools
on:
  push:
    paths: ["config.yaml"]
  workflow_dispatch:

jobs:
  sync:
    runs-on: ubuntu-latest
    steps:
      - uses: actions/checkout@v4

      - name: Install yq
        run: |
          sudo wget -qO /usr/local/bin/yq \
            https://github.com/mikefarah/yq/releases/latest/download/yq_linux_amd64
          sudo chmod +x /usr/local/bin/yq

      - name: Download tools
        run: ./download.sh

      - name: Upload to Artifactory
        env:
          ARTIFACTORY_USER: ${{ secrets.ARTIFACTORY_USER }}
          ARTIFACTORY_TOKEN: ${{ secrets.ARTIFACTORY_TOKEN }}
        run: ./upload.sh

      - name: Publish to S3
        env:
          AWS_ACCESS_KEY_ID: ${{ secrets.AWS_ACCESS_KEY_ID }}
          AWS_SECRET_ACCESS_KEY: ${{ secrets.AWS_SECRET_ACCESS_KEY }}
        run: ./publish-s3.sh
```

### GitLab CI Example

```yaml
stages:
  - download
  - upload
  - publish

variables:
  YQ_VERSION: "4.45.1"

.install_yq: &install_yq
  - wget -qO /usr/local/bin/yq
    "https://github.com/mikefarah/yq/releases/download/v${YQ_VERSION}/yq_linux_amd64"
  - chmod +x /usr/local/bin/yq

download:
  stage: download
  image: alpine:3.19
  before_script:
    - apk add --no-cache bash curl tar gzip unzip
    - *install_yq
  script:
    - ./download.sh
  artifacts:
    paths:
      - downloads/
    expire_in: 1 day
  rules:
    - changes:
        - config.yaml
    - when: manual

upload-artifactory:
  stage: upload
  image: alpine:3.19
  needs: [download]
  before_script:
    - apk add --no-cache bash curl
    - *install_yq
  script:
    - ./upload.sh
  variables:
    ARTIFACTORY_USER: $ARTIFACTORY_USER
    ARTIFACTORY_TOKEN: $ARTIFACTORY_TOKEN

publish-s3:
  stage: publish
  image: amazon/aws-cli:latest
  needs: [download]
  before_script:
    - yum install -y tar gzip
    - *install_yq
  script:
    - ./publish-s3.sh
  variables:
    AWS_ACCESS_KEY_ID: $AWS_ACCESS_KEY_ID
    AWS_SECRET_ACCESS_KEY: $AWS_SECRET_ACCESS_KEY
    AWS_DEFAULT_REGION: $AWS_DEFAULT_REGION
```

---

## License

GNU

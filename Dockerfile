FROM alpine:3.19

LABEL maintainer="tools-sync"
LABEL description="Containerised environment for tools-sync"

# Install runtime dependencies
RUN apk add --no-cache \
    bash \
    curl \
    tar \
    gzip \
    unzip \
    jq \
    aws-cli \
    && rm -rf /var/cache/apk/*

# Install yq
ARG YQ_VERSION=4.45.1
RUN ARCH="$(uname -m)" && \
    case "${ARCH}" in \
      x86_64|amd64)  YQ_ARCH="amd64" ;; \
      aarch64|arm64) YQ_ARCH="arm64" ;; \
      *) echo "Unsupported arch: ${ARCH}" && exit 1 ;; \
    esac && \
    curl -fsSL "https://github.com/mikefarah/yq/releases/download/v${YQ_VERSION}/yq_linux_${YQ_ARCH}" \
      -o /usr/local/bin/yq && \
    chmod +x /usr/local/bin/yq

WORKDIR /app

# Copy project files
COPY lib/       ./lib/
COPY tools/     ./tools/
COPY download.sh upload.sh publish-s3.sh ./
COPY config.yaml ./

# Make scripts executable
RUN chmod +x download.sh upload.sh publish-s3.sh

# Default: download all tools
ENTRYPOINT ["./download.sh"]

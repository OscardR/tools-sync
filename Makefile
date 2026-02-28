.PHONY: download upload publish-s3 docker-build docker-run lint clean help

CONFIG ?= config.yaml

# ── Main targets ─────────────────────────────────────────────────────────────

## Download all enabled tools
download:
	CONFIG_FILE=$(CONFIG) ./download.sh

## Upload downloaded tools to Artifactory
upload:
	CONFIG_FILE=$(CONFIG) ./upload.sh

## Publish downloaded tools to S3
publish-s3:
	CONFIG_FILE=$(CONFIG) ./publish-s3.sh

## Publish using S3 sync mode
publish-s3-sync:
	CONFIG_FILE=$(CONFIG) ./publish-s3.sh --sync

# ── Docker ───────────────────────────────────────────────────────────────────

## Build Docker image
docker-build:
	docker build -t tools-sync:latest .

## Run download inside Docker
docker-run:
	docker run --rm \
		-v "$$(pwd)/downloads:/app/downloads" \
		-v "$$(pwd)/$(CONFIG):/app/config.yaml:ro" \
		tools-sync:latest

## Run upload inside Docker (requires credentials)
docker-upload:
	docker run --rm \
		-e ARTIFACTORY_USER \
		-e ARTIFACTORY_TOKEN \
		-v "$$(pwd)/downloads:/app/downloads" \
		-v "$$(pwd)/$(CONFIG):/app/config.yaml:ro" \
		tools-sync:latest ./upload.sh

## Run S3 publish inside Docker (requires AWS credentials)
docker-publish-s3:
	docker run --rm \
		-e AWS_ACCESS_KEY_ID \
		-e AWS_SECRET_ACCESS_KEY \
		-e AWS_DEFAULT_REGION \
		-v "$$(pwd)/downloads:/app/downloads" \
		-v "$$(pwd)/$(CONFIG):/app/config.yaml:ro" \
		tools-sync:latest ./publish-s3.sh

# ── Quality ──────────────────────────────────────────────────────────────────

## Lint all shell scripts with shellcheck
lint:
	@echo "Running shellcheck…"
	@find . -name '*.sh' -not -path './.git/*' | xargs shellcheck

## Validate YAML config
validate-config:
	@echo "Validating $(CONFIG)…"
	@yq eval '.' $(CONFIG) > /dev/null && echo "✓ Config is valid"

# ── Cleanup ──────────────────────────────────────────────────────────────────

## Remove all downloaded tools
clean:
	rm -rf downloads/

# ── Help ─────────────────────────────────────────────────────────────────────

## Show available targets
help:
	@echo "tools-sync – Available targets:"
	@echo ""
	@grep -E '^## ' Makefile | sed 's/^## /  /'
	@echo ""
	@echo "Usage: make <target> [CONFIG=path/to/config.yaml]"

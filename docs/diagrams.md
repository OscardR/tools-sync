# tools-sync — Architecture & Activity Diagrams

## Architecture Overview

![Architecture Diagram](architecture.png)

<details>
    <summary>Architecture Diagram</summary>

### Eraser.io

```eraser.io
title DevOps Tool Distribution System

Configuration [color: purple, icon: settings] {
config yaml [icon: file-text, label: "config.yaml"]
}

Orchestration [color: blue, icon: terminal] {
download sh [icon: download, label: "download.sh"]
upload sh [icon: upload, label: "upload.sh"]
publish s3 sh [icon: cloud, label: "publish-s3.sh"]
}

Core Libraries [color: green, icon: book] {
common sh [icon: code, label: "lib/common.sh"]
config lib sh [icon: code, label: "lib/config.sh"]
artifactory lib sh [icon: code, label: "lib/artifactory.sh"]
s3 lib sh [icon: code, label: "lib/s3.sh"]
}

Tool Scripts [color: red, icon: tool] {
kubectl sh [icon: k8s, label: "tools/kubectl.sh"]
helm sh [icon: helm, label: "tools/helm.sh"]
terraform sh [icon: terraform, label: "tools/terraform.sh"]
other tools [icon: package, label: "tools/... (20 total)"]
}

External Systems [color: yellow, icon: globe] {
GitHub Releases [icon: github]
JFrog Artifactory [icon: jfrog]
AWS S3 Bucket [icon: aws-s3]
}

Local Storage [color: gray, icon: folder] {
downloads dir [icon: folder, label: "downloads/"]
}

// Configuration connections

// Download script connections

// Upload script connections
upload sh > artifactory lib sh

// S3 publish script connections
publish s3 sh > s3 lib sh

// Tool scripts to external systems

// Tool scripts to local storage

// Library to external system connections
artifactory lib sh > JFrog Artifactory: REST API PUT
s3 lib sh > AWS S3 Bucket: aws s3 cp

// Local storage to orchestration

legend {
[connection: ">", label: "Data flow / dependency"]
[color: purple, label: "Configuration"]
[color: blue, label: "Orchestration scripts"]
[color: green, label: "Core libraries"]
[color: red, label: "Tool scripts"]
[color: yellow, label: "External systems"]
}
config yaml > Orchestration
download sh > Tool Scripts
Orchestration > common sh
Orchestration > config lib sh
Tool Scripts > GitHub Releases: curl
Tool Scripts > downloads dir: save
upload sh < downloads dir: read
publish s3 sh < downloads dir: read

```

### Mermaid

```mermaid
graph TB
    subgraph "Configuration"
        CONFIG["config.yaml<br/>Tools, versions,<br/>targets"]
    end

    subgraph "Orchestration"
        DL["download.sh"]
        UL["upload.sh"]
        S3P["publish-s3.sh"]
    end

    subgraph "Core Libraries"
        COMMON["lib/common.sh<br/>Logging, platform<br/>detection, curl wrapper"]
        CFGLIB["lib/config.sh<br/>yq wrapper"]
        ARTLIB["lib/artifactory.sh<br/>REST API client"]
        S3LIB["lib/s3.sh<br/>AWS S3 client"]
    end

    subgraph "Tool Scripts"
        direction LR
        T1["tools/kubectl.sh"]
        T2["tools/helm.sh"]
        T3["tools/terraform.sh"]
        TN["tools/...  (20 total)"]
    end

    subgraph "External Systems"
        GH["GitHub Releases<br/>HashiCorp, AWS, etc."]
        AF["JFrog Artifactory"]
        S3["AWS S3 Bucket"]
    end

    subgraph "Local"
        DLD["downloads/<br/>├── kubectl/1.32.1/<br/>├── helm/3.17.0/<br/>└── ..."]
    end

    CONFIG --> DL
    CONFIG --> UL
    CONFIG --> S3P

    DL --> COMMON
    DL --> CFGLIB
    DL --> T1 & T2 & T3 & TN

    UL --> COMMON
    UL --> CFGLIB
    UL --> ARTLIB

    S3P --> COMMON
    S3P --> CFGLIB
    S3P --> S3LIB

    T1 & T2 & T3 & TN -->|"curl"| GH
    T1 & T2 & T3 & TN -->|"save"| DLD

    ARTLIB -->|"REST API PUT"| AF
    S3LIB -->|"aws s3 cp"| S3

    DLD -->|"read"| UL
    DLD -->|"read"| S3P

    classDef config fill:#f9f,stroke:#333,stroke-width:2px
    classDef orch fill:#bbf,stroke:#333,stroke-width:2px
    classDef lib fill:#bfb,stroke:#333,stroke-width:2px
    classDef tool fill:#fbb,stroke:#333,stroke-width:2px
    classDef ext fill:#ff9,stroke:#333,stroke-width:2px
    classDef local fill:#ddd,stroke:#333,stroke-width:2px

    class CONFIG config
    class DL,UL,S3P orch
    class COMMON,CFGLIB,ARTLIB,S3LIB lib
    class T1,T2,T3,TN tool
    class GH,AF,S3 ext
    class DLD local
```

</details>

## Activity Diagram — Full Workflow

```mermaid
flowchart TD
    START([Start]) --> EDIT["Edit config.yaml<br/>Set tool versions & targets"]
    EDIT --> DL["Run ./download.sh"]

    DL --> PARSE_DL["Parse config<br/>Detect platform"]
    PARSE_DL --> LOOP_START{"More tools?"}

    LOOP_START -->|Yes| SOURCE["Source tools/<name>.sh"]
    SOURCE --> EXISTS{"Already<br/>downloaded?"}
    EXISTS -->|Yes| SKIP["Skip (idempotent)"]
    EXISTS -->|No| FETCH["Download from<br/>official source"]
    FETCH --> EXTRACT["Extract / chmod +x"]
    EXTRACT --> SAVE["Save to<br/>downloads/<tool>/<version>/"]
    SKIP --> LOOP_START
    SAVE --> LOOP_START

    LOOP_START -->|No| SUMMARY["Print download summary"]

    SUMMARY --> DECISION{"Upload<br/>destination?"}

    DECISION -->|Artifactory| UL["Run ./upload.sh"]
    UL --> AUTH["Validate credentials<br/>ARTIFACTORY_USER/TOKEN"]
    AUTH --> WALK_UL["Walk downloads/ directory"]
    WALK_UL --> CHECK_ART{"Artifact<br/>exists?"}
    CHECK_ART -->|Yes| SKIP_UL["Skip upload"]
    CHECK_ART -->|No| PUT["PUT with checksum<br/>via REST API"]
    PUT --> UL_DONE["Upload complete ✓"]
    SKIP_UL --> UL_DONE

    DECISION -->|S3| S3P["Run ./publish-s3.sh"]
    S3P --> S3_MODE{"--sync<br/>flag?"}
    S3_MODE -->|Yes| SYNC["aws s3 sync"]
    S3_MODE -->|No| WALK_S3["Upload individual files"]
    SYNC --> S3_DONE["S3 publish complete ✓"]
    WALK_S3 --> S3_DONE

    DECISION -->|Both| BOTH["Run upload.sh then<br/>publish-s3.sh"]
    BOTH --> UL
    BOTH --> S3P

    UL_DONE --> FINISH([Done])
    S3_DONE --> FINISH
```

## Sequence Diagram — Download, Upload & Publish

```mermaid
sequenceDiagram
    actor User
    participant DS as download.sh
    participant Cfg as lib/config.sh<br/>(yq)
    participant TS as tools/*.sh
    participant DL as lib/common.sh<br/>(curl)
    participant FS as downloads/
    participant US as upload.sh
    participant Art as lib/artifactory.sh
    participant AF as Artifactory
    participant PS as publish-s3.sh
    participant S3L as lib/s3.sh
    participant S3 as AWS S3

    Note over User,S3: Phase 1 – Download

    User ->> DS: ./download.sh [tool...]
    DS ->> Cfg: config_get_tool_list()
    Cfg -->> DS: [kubectl, helm, ...]
    DS ->> Cfg: config_get_os() / config_get_arch()
    Cfg -->> DS: linux/amd64

    loop For each tool
        DS ->> Cfg: config_get_tool_version(tool)
        Cfg -->> DS: version
        DS ->> TS: source tools/<tool>.sh
        TS -->> DS: TOOL_URL, TOOL_POST_CMD?
        DS ->> DS: Check if binary exists
        alt Already downloaded
            DS ->> DS: Skip
        else Not downloaded
            DS ->> DL: download_file(TOOL_URL, dest)
            DL ->> DL: curl with retry
            DL -->> DS: file saved
            opt TOOL_POST_CMD set
                DS ->> DS: eval TOOL_POST_CMD (tar/unzip)
            end
            DS ->> FS: chmod +x binary
        end
    end

    DS -->> User: Summary (downloaded / skipped / failed)

    Note over User,S3: Phase 2 – Upload to Artifactory

    User ->> US: ./upload.sh
    US ->> Cfg: artifactManager.url, repository
    Cfg -->> US: URL, repo

    loop For each file in downloads/
        US ->> Art: artifactory_check_exists(repo_path)
        Art ->> AF: HEAD request
        AF -->> Art: 200 / 404
        alt Already exists
            Art -->> US: skip
        else Not uploaded
            Art ->> Art: compute SHA-256
            Art ->> AF: PUT with checksum header
            AF -->> Art: 201 Created
            Art -->> US: uploaded ✓
        end
    end

    US -->> User: Upload summary

    Note over User,S3: Phase 3 – Publish to S3

    User ->> PS: ./publish-s3.sh [--sync]
    PS ->> Cfg: s3.bucket, s3.region
    Cfg -->> PS: bucket, region

    alt --sync flag
        PS ->> S3L: s3_sync_dir(downloads/)
        S3L ->> S3: aws s3 sync
        S3 -->> S3L: synced ✓
    else Individual uploads
        loop For each file in downloads/
            PS ->> S3L: s3_upload(file, key)
            S3L ->> S3: aws s3 cp
            S3 -->> S3L: uploaded ✓
        end
    end

    PS -->> User: S3 publish summary
```

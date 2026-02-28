# tools-sync — Architecture & Activity Diagrams

## Architecture Overview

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

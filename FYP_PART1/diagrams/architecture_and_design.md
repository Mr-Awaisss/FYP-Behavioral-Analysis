# System Design & Architecture Proposals (Part 1)

## 1. Three-Tier System Architecture
```mermaid
flowchart TD
    subgraph Presentation["Presentation Layer (Flutter Mobile App - Android & iOS)"]
        UI1["Structured Question Interface"]
        UI2["Real-Time Keystroke Listener"]
        UI3["Client-Side Feature Extractor"]
        UI4["Behavioral Analysis Dashboard"]
        UI1 --> UI2 --> UI3
    end

    subgraph Application["Application Layer (FastAPI Backend - Part 2)"]
        API["REST API Gateway (/predict, /health)"]
        PREP["Preprocessing & Feature Engineering Pipeline"]
        INF1["Best Stress Model (Joblib)"]
        INF2["Best Confidence Model (Joblib)"]
        API --> PREP
        PREP --> INF1
        PREP --> INF2
    end

    subgraph Data["Data & Model Layer"]
        MOD["Saved Models & Metadata (models/)"]
        DB["Firebase / Anonymized Session Logs"]
    end

    UI3 -->|JSON Feature Vector| API
    INF1 -->|Stress Category + Probabilities| UI4
    INF2 -->|Confidence Category + Probabilities| UI4
    API <--> DB
    MOD --> INF1
    MOD --> INF2
```

## 2. Use-Case Diagram
```mermaid
flowchart LR
    User(["End User / Student / Candidate"])
    Admin(["Researcher / Reviewer"])

    subgraph System["Keystroke Behavioral Analysis System"]
        UC1["Answer Structured Questions"]
        UC2["Capture Anonymized Keystroke Timing"]
        UC3["Compute Behavioral Feature Vector"]
        UC4["Estimate Stress & Confidence Levels"]
        UC5["View Behavioral Analytics Dashboard"]
        UC6["Review Aggregated Anonymized Logs"]
    end

    User --> UC1
    UC1 --> UC2
    UC2 --> UC3
    UC3 --> UC4
    UC4 --> UC5
    User --> UC5
    Admin --> UC6
```

## 3. Data Flow Diagram (Level 1)
```mermaid
flowchart LR
    U["Participant"] -->|Keystroke Timestamps & Edits| FE["Feature Extraction Engine"]
    FE -->|20 Raw Behavioral Features| API["FastAPI /predict Endpoint"]
    API -->|Feature Dict| ENG["BehavioralFeatureEngineer (+6 Features)"]
    ENG -->|26 Features| IMP["Median Imputer & RobustScaler"]
    IMP -->|Scaled Vector| M1["Stress Classifier"]
    IMP -->|Scaled Vector| M2["Confidence Classifier"]
    M1 -->|Stress Prediction| RES["JSON Response Builder"]
    M2 -->|Confidence Prediction| RES
    RES -->|Dashboard Metrics| U
    RES -->|Anonymized Log| DB[("Session Repository")]
```

## 4. Database Design Proposal (ER Diagram)
```mermaid
erDiagram
    PARTICIPANTS {
        string user_id PK
        datetime created_at
        string cohort_tag
    }
    QUESTIONS {
        int question_id PK
        string category
        int word_count
        int difficulty
        boolean is_baseline
    }
    KEYSTROKE_SESSIONS {
        string session_id PK
        string user_id FK
        int question_id FK
        float typing_speed_wpm
        float mean_iki_ms
        float avg_pause_duration_s
        float backspace_ratio
        float response_initiation_time_s
        datetime recorded_at
    }
    PREDICTIONS {
        string prediction_id PK
        string session_id FK
        string stress_category
        float stress_prob_high
        string confidence_category
        float confidence_prob_high
        string model_version
    }

    PARTICIPANTS ||--o{ KEYSTROKE_SESSIONS : completes
    QUESTIONS ||--o{ KEYSTROKE_SESSIONS : prompts
    KEYSTROKE_SESSIONS ||--|| PREDICTIONS : generates
```

## 5. Machine Learning Pipeline Diagram
```mermaid
flowchart LR
    RAW["Raw CSV (307 rows, 32 users)"] --> VAL["Schema & Quality Validation"]
    VAL --> SPLIT["StratifiedGroupKFold Holdout (user_id)"]
    SPLIT -->|Train Users (25)| FE["Feature Engineering (+6 features)"]
    SPLIT -->|Test Users (7, Unseen)| EVAL["Final Holdout Evaluation"]
    FE --> IMP["Median Imputer + RobustScaler"]
    IMP --> CV["4-Fold StratifiedGroupKFold GridSearchCV"]
    CV --> RF["Random Forest (balanced)"]
    CV --> SVM["SVM (RBF/Linear, balanced)"]
    CV --> NN["Neural Network (MLP + SMOTE in fold)"]
    RF --> EVAL
    SVM --> EVAL
    NN --> EVAL
    EVAL --> SAVE["Save Best Pipelines (.joblib) + Metadata"]
```

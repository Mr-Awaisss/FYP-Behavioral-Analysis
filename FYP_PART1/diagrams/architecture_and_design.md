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
        INF2["Best Confidence Model (Joblib)"]
        API --> PREP
        PREP --> INF2
    end

    subgraph Data["Data & Model Layer"]
        MOD["Saved Model & Metadata (models/)"]
        DB["Firebase / Anonymized Session Logs"]
    end

    UI3 -->|JSON Feature Vector| API
    INF2 -->|Confidence Category + Probabilities| UI4
    API <--> DB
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
        UC4["Estimate Confidence Levels"]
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
    FE -->|11 typing features| API["FastAPI /predict Endpoint"]
    API -->|Feature Dict| ENG["Validate input and order columns"]
    ENG -->|11 validated inputs| IMP["Median Imputer & RobustScaler"]
    IMP -->|Scaled Vector| M2["Confidence Classifier"]
    M2 -->|Confidence Prediction| RES["JSON Response Builder"]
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
        float response_start_ms
        float trial_completion_ms
        float typing_duration_ms
        int keypress_count
        float keypresses_per_minute
        float mean_interkey_ms
        float std_interkey_ms
        int backspace_count
        float backspace_rate
        int pause_count
        float mean_pause_ms
        datetime recorded_at
    }
    PREDICTIONS {
        string prediction_id PK
        string session_id FK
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
    RAW["Confidence CSV (8,256 rows, 103 participants)"] --> VAL["Validate all rows + 3-Class Binning"]
    VAL --> SPLIT["GroupShuffleSplit 80/20 Holdout (participant_id)"]
    SPLIT -->|82 participants, 6,592 responses| FE["Select 11 Confidence Features"]
    SPLIT -->|21 participants, 1,664 responses| EVAL["Final Holdout Evaluation"]
    FE --> IMP["Median Imputer + RobustScaler"]
    IMP --> CV["4-Fold StratifiedGroupKFold GridSearchCV"]
    CV --> RF["Random Forest (tuned class weights)"]
    CV --> SVM["SVM (RBF, tuned class weights)"]
    RF --> EVAL
    SVM --> EVAL
    EVAL --> SAVE["Save CV winner (.joblib) + Metadata"]
```

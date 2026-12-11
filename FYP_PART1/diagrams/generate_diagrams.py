"""Generate PNG diagrams for System Architecture, ML Pipeline, and Flutter UI Wireframes."""

from pathlib import Path
import matplotlib
matplotlib.use("Agg")
import matplotlib.pyplot as plt
from matplotlib.patches import FancyBboxPatch

OUT_DIR = Path(__file__).resolve().parent


def _box(ax, x, y, w, h, text, fc="#ebf8ff", ec="#2b6cb0", fontsize=9, bold=False):
    patch = FancyBboxPatch(
        (x, y), w, h,
        boxstyle="round,pad=0.02,rounding_size=0.02",
        facecolor=fc, edgecolor=ec, linewidth=1.6,
    )
    ax.add_patch(patch)
    ax.text(
        x + w / 2, y + h / 2, text,
        ha="center", va="center", fontsize=fontsize,
        fontweight="bold" if bold else "normal", color="#1a202c",
    )


def _arrow(ax, x1, y1, x2, y2):
    ax.annotate(
        "", xy=(x2, y2), xytext=(x1, y1),
        arrowprops=dict(arrowstyle="->", color="#4a5568", lw=1.6),
    )


def draw_system_architecture():
    fig, ax = plt.subplots(figsize=(11, 7))
    ax.set_xlim(0, 1)
    ax.set_ylim(0, 1)
    ax.axis("off")
    ax.set_title("Three-Tier System Architecture (FYP Part 1 Design)", fontsize=13, fontweight="bold", pad=12)

    # Presentation layer
    _box(ax, 0.05, 0.72, 0.90, 0.22, "", fc="#f7fafc", ec="#3182ce")
    ax.text(0.50, 0.91, "1. Presentation Layer (Flutter Mobile App — Android & iOS)", ha="center", fontweight="bold", fontsize=10, color="#2b6cb0")
    _box(ax, 0.08, 0.75, 0.19, 0.12, "Structured\nQuestion UI", fc="#ebf8ff", ec="#3182ce")
    _box(ax, 0.30, 0.75, 0.19, 0.12, "Keystroke Event\nCapture", fc="#ebf8ff", ec="#3182ce")
    _box(ax, 0.52, 0.75, 0.19, 0.12, "Client Feature\nExtractor (20)", fc="#ebf8ff", ec="#3182ce")
    _box(ax, 0.74, 0.75, 0.18, 0.12, "Behavioral\nDashboard", fc="#e6fffa", ec="#319795")
    _arrow(ax, 0.27, 0.81, 0.30, 0.81)
    _arrow(ax, 0.49, 0.81, 0.52, 0.81)

    # Application layer
    _box(ax, 0.05, 0.38, 0.90, 0.24, "", fc="#f7fafc", ec="#38a169")
    ax.text(0.50, 0.59, "2. Application Layer (Python FastAPI Backend — Part 2)", ha="center", fontweight="bold", fontsize=10, color="#2f855a")
    _box(ax, 0.08, 0.42, 0.19, 0.13, "REST API\n/predict", fc="#f0fff4", ec="#38a169")
    _box(ax, 0.30, 0.42, 0.22, 0.13, "Preprocessing &\nFeature Engineering\n(26 Features)", fc="#f0fff4", ec="#38a169")
    _box(ax, 0.55, 0.42, 0.18, 0.13, "Stress Model\nInference", fc="#fefcbf", ec="#d69e2e")
    _box(ax, 0.75, 0.42, 0.17, 0.13, "Confidence Model\nInference", fc="#fefcbf", ec="#d69e2e")
    _arrow(ax, 0.61, 0.75, 0.18, 0.55)
    _arrow(ax, 0.27, 0.48, 0.30, 0.48)
    _arrow(ax, 0.52, 0.48, 0.55, 0.48)
    _arrow(ax, 0.52, 0.48, 0.75, 0.48)
    _arrow(ax, 0.83, 0.55, 0.83, 0.75)

    # Data layer
    _box(ax, 0.05, 0.08, 0.90, 0.20, "", fc="#f7fafc", ec="#805ad5")
    ax.text(0.50, 0.25, "3. Data & Model Layer", ha="center", fontweight="bold", fontsize=10, color="#6b46c1")
    _box(ax, 0.10, 0.11, 0.24, 0.11, "Saved Pipelines\n(models/*.joblib)", fc="#faf5ff", ec="#805ad5")
    _box(ax, 0.38, 0.11, 0.24, 0.11, "Model Metadata\n& Config (JSON)", fc="#faf5ff", ec="#805ad5")
    _box(ax, 0.66, 0.11, 0.24, 0.11, "Anonymized Session\nLogs (Firebase)", fc="#faf5ff", ec="#805ad5")
    _arrow(ax, 0.22, 0.22, 0.64, 0.42)
    _arrow(ax, 0.78, 0.38, 0.78, 0.22)

    plt.tight_layout()
    plt.savefig(OUT_DIR / "system_architecture.png", dpi=200, bbox_inches="tight")
    plt.close()


def draw_ml_pipeline():
    fig, ax = plt.subplots(figsize=(12, 4.5))
    ax.set_xlim(0, 1)
    ax.set_ylim(0, 1)
    ax.axis("off")
    ax.set_title("Participant-Independent ML Pipeline (FYP Part 1)", fontsize=13, fontweight="bold", pad=10)

    steps = [
        (0.02, 0.42, 0.14, 0.22, "Raw CSV\n307 rows\n32 users", "#edf2f7", "#4a5568"),
        (0.19, 0.42, 0.15, 0.22, "StratifiedGroupKFold\nSplit by user_id\n(25 Train / 7 Test)", "#ebf8ff", "#2b6cb0"),
        (0.37, 0.42, 0.16, 0.22, "Feature Engineering\n20 Raw + 6 Derived\nMedian Impute + Scale", "#e6fffa", "#2c7a7b"),
        (0.56, 0.62, 0.17, 0.20, "Random Forest\n(class_weight=balanced)", "#fefcbf", "#b7791f"),
        (0.56, 0.38, 0.17, 0.20, "SVM (RBF/Linear)\n(class_weight=balanced)", "#fefcbf", "#b7791f"),
        (0.56, 0.14, 0.17, 0.20, "Neural Network (MLP)\n(SMOTE inside CV fold)", "#fefcbf", "#b7791f"),
        (0.77, 0.42, 0.20, 0.22, "Unseen Test Eval\n& Save Best Model\n(.joblib + metadata)", "#f0fff4", "#276749"),
    ]
    for x, y, w, h, txt, fc, ec in steps:
        _box(ax, x, y, w, h, txt, fc=fc, ec=ec, fontsize=8.5)

    _arrow(ax, 0.16, 0.53, 0.19, 0.53)
    _arrow(ax, 0.34, 0.53, 0.37, 0.53)
    _arrow(ax, 0.53, 0.53, 0.56, 0.72)
    _arrow(ax, 0.53, 0.53, 0.56, 0.48)
    _arrow(ax, 0.53, 0.53, 0.56, 0.24)
    _arrow(ax, 0.73, 0.72, 0.77, 0.53)
    _arrow(ax, 0.73, 0.48, 0.77, 0.53)
    _arrow(ax, 0.73, 0.24, 0.77, 0.53)

    plt.tight_layout()
    plt.savefig(OUT_DIR / "ml_pipeline.png", dpi=200, bbox_inches="tight")
    plt.close()


def draw_flutter_wireframes():
    fig, axes = plt.subplots(1, 3, figsize=(13, 6))
    screens = [
        ("Screen 1: Question & Capture", [
            (0.08, 0.85, 0.84, 0.09, "Question 3 of 10  |  Category: Ethics", "#2b6cb0", "#ebf8ff"),
            (0.08, 0.62, 0.84, 0.19, "Prompt:\n\"Describe a situation where you\nhad to make a difficult decision...\"", "#4a5568", "#f7fafc"),
            (0.08, 0.32, 0.84, 0.26, "[ Text Input Area ]\n\nCapturing silently:\n- WPM & Inter-keystroke interval\n- Pauses (>1s, >2s) & Backspaces", "#3182ce", "#ffffff"),
            (0.08, 0.18, 0.84, 0.09, "Live Status: 44.2 WPM | 2 Pauses", "#319795", "#e6fffa"),
            (0.25, 0.06, 0.50, 0.08, "SUBMIT RESPONSE", "#2f855a", "#c6f6d5"),
        ]),
        ("Screen 2: Behavioral Dashboard", [
            (0.08, 0.85, 0.84, 0.09, "Behavioral Analysis Results", "#2b6cb0", "#ebf8ff"),
            (0.08, 0.63, 0.84, 0.18, "Estimated Stress Level:\nLOW  (Confidence: 74%)", "#c53030", "#fff5f5"),
            (0.08, 0.42, 0.84, 0.18, "Estimated Confidence Level:\nHIGH (Confidence: 81%)", "#2b6cb0", "#ebf8ff"),
            (0.08, 0.20, 0.84, 0.18, "Keystroke Indicators:\n- Initiation: 6.2s  | Speed: 46 WPM\n- Avg Pause: 1.4s | Backspace: 5%", "#4a5568", "#f7fafc"),
            (0.08, 0.06, 0.84, 0.09, "Note: Behavioral estimate only (non-clinical)", "#718096", "#edf2f7"),
        ]),
        ("Screen 3: Session History", [
            (0.08, 0.85, 0.84, 0.09, "Session History (Anonymized)", "#2b6cb0", "#ebf8ff"),
            (0.08, 0.66, 0.84, 0.15, "Session #104 — Academic\nStress: Low | Confidence: High", "#4a5568", "#f7fafc"),
            (0.08, 0.48, 0.84, 0.15, "Session #103 — Ethics\nStress: Moderate | Confidence: Moderate", "#4a5568", "#f7fafc"),
            (0.08, 0.30, 0.84, 0.15, "Session #102 — Baseline\nStress: Low | Confidence: High", "#4a5568", "#f7fafc"),
            (0.20, 0.08, 0.60, 0.10, "NEW ASSESSMENT", "#2b6cb0", "#bee3f8"),
        ]),
    ]

    for ax, (title, boxes) in zip(axes, screens):
        ax.set_xlim(0, 1)
        ax.set_ylim(0, 1)
        ax.axis("off")
        _box(ax, 0.02, 0.02, 0.96, 0.96, "", fc="#ffffff", ec="#2d3748")
        ax.set_title(title, fontsize=10.5, fontweight="bold", pad=8)
        for x, y, w, h, txt, ec, fc in boxes:
            _box(ax, x, y, w, h, txt, fc=fc, ec=ec, fontsize=8)

    plt.tight_layout()
    plt.savefig(OUT_DIR / "flutter_ui_wireframes.png", dpi=200, bbox_inches="tight")
    plt.close()


if __name__ == "__main__":
    draw_system_architecture()
    draw_ml_pipeline()
    draw_flutter_wireframes()
    print("Diagrams generated successfully.")

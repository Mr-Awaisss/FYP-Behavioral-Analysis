from config import FEATURES, REPORTS_OUTPUT_DIR


def run_eda(data, target):
    """Compute per-class descriptive statistics and save them to outputs/reports/."""
    REPORTS_OUTPUT_DIR.mkdir(parents=True, exist_ok=True)
    summary = data.groupby(target)[FEATURES[target]].describe()
    summary.to_csv(REPORTS_OUTPUT_DIR / f"{target}_summary.csv")
    return summary

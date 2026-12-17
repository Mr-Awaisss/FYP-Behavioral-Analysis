from sklearn.ensemble import RandomForestClassifier

from config import RANDOM_STATE
from src.models.training import train_classifier


def train_random_forest(train_df, test_df, target_col):
    """Train and tune a Random Forest classifier using grouped CV."""
    return train_classifier(
        train_df, test_df, target_col, "Random Forest",
        RandomForestClassifier(n_estimators=120, random_state=RANDOM_STATE),
        # Tune leaf size (regularization) and class weighting (handles class imbalance)
        {"clf__min_samples_leaf": [1, 5], "clf__class_weight": [None, "balanced"]},
    )

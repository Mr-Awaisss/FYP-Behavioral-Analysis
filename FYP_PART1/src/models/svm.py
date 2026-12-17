from sklearn.svm import SVC

from config import RANDOM_STATE
from src.models.training import train_classifier


def train_svm(train_df, test_df, target_col):
    """Train and tune an RBF SVM classifier using grouped CV."""
    return train_classifier(
        train_df,
        test_df,
        target_col,
        "SVM",
        # Model selection uses hard labels. Calibrate only if selected for export.
        SVC(random_state=RANDOM_STATE),
        # Tune regularization C and class weighting
        {"clf__C": [1, 5], "clf__class_weight": [None, "balanced"]},
    )

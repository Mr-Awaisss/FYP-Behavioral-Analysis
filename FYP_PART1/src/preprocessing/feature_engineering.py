from sklearn.impute import SimpleImputer
from sklearn.pipeline import make_pipeline
from sklearn.preprocessing import RobustScaler


def build_preprocessing_pipeline():
    """Impute missing values with the training median and scale robustly against outliers."""
    # Single-key responses have no interkey intervals or typing speed.
    return make_pipeline(SimpleImputer(strategy="median"), RobustScaler())

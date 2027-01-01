# Kaggle notebook metadata

1. Replace `KAGGLE_USERNAME` in `kernel-metadata.json` with the Kaggle account name.
2. From the repository root, push with the Kaggle API after installing `kaggle`:

```bash
kaggle kernels push -p kaggle
```

The kernel reads `../notebooks/analysis.ipynb`, enables internet, and can attach `fedesoriano/cirrhosis-prediction-dataset` as a fallback data source. The notebook's primary data path is the public Rdatasets CSV.

.PHONY: all packages analysis notebook python-notebook clean

R ?= Rscript

all: analysis notebook

packages:
	$(R) -e 'source("R/00_packages.R"); ensure_packages()'

analysis: packages
	$(R) R/run_analysis.R

notebook: packages
	python3 -m nbconvert --to notebook --execute notebooks/analysis.ipynb --output analysis.ipynb --ExecutePreprocessor.timeout=600 --ExecutePreprocessor.kernel_name=ir

python-notebook:
	python3 -m pip install -r requirements-python.txt
	python3 -m nbconvert --to notebook --execute notebooks/analysis_python.ipynb --output analysis_python.ipynb --ExecutePreprocessor.timeout=600 --ExecutePreprocessor.kernel_name=python3

clean:
	rm -rf figures/*.png tables/*.csv tables/*.json

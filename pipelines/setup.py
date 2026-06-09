# setup.py
import setuptools
setuptools.setup(
    name="rideco_pipeline",
    version="1.0",
    install_requires=["apache-beam[gcp]", "pandas", "pyarrow"],
)

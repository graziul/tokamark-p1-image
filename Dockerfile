# Pre-built P1 / trusted scorer image for tokamark-grader HF Jobs.
#
# Matches the Python 3.12 runtime of IMAGE='python:3.12' while pre-creating /p1
# and installing runner/requirements-p1.txt (PyTorch CPU wheels + PyPI wheels)
# so runner, cache-build, and scorer jobs skip ~1-3 min of venv + pip install.
#
# System package audit:
# - gcc / build-essential: NOT needed. Both requirements-p1.txt (launch_job.py /
#   d3_launch.py) and submission P2 installs (runner/p2_install.py) pass
#   --only-binary=:all:, so no sdist/C extensions are compiled at build or run time.
# - git: NOT needed. Upstream tokamark files are fetched via GitHub HTTPS API
#   (p1_materialize.py), submissions via huggingface_hub.snapshot_download
#   (p2_install.py), and artifacts via `hf download` (d3_launch.py).
# - bash, coreutils (cp, mkdir, find, sort, xargs, sha256sum), util-linux
#   (unshare), libc6 (ctypes libc.so.6 in mediation.py): Essential in Debian slim.
# - ca-certificates: Explicitly installed/kept current for HTTPS calls to
#   GitHub, PyPI, Hugging Face Hub, and FAIR-MAST S3.

FROM python:3.12-slim

RUN apt-get update \
    && apt-get install -y --no-install-recommends ca-certificates \
    && rm -rf /var/lib/apt/lists/*

COPY requirements-p1.txt /tmp/requirements-p1.txt

RUN python -m venv /p1 \
    && /p1/bin/pip install --no-cache-dir --only-binary=:all: \
       --index-url https://download.pytorch.org/whl/cpu \
       --extra-index-url https://pypi.org/simple \
       -r /tmp/requirements-p1.txt \
    && rm -f /tmp/requirements-p1.txt \
    && /p1/bin/python -c "import torch, zarr, fsspec, s3fs, xarray, pyarrow, pandas, sklearn, tensordict, huggingface_hub; print('P1 OK', torch.__version__)"

# Ensure /p1 is readable/executable by non-root mediation UIDs (INSTALL_UID=65533,
# WORKER_UID=65534), since p2_install.py invokes /p1/bin/python -m venv via dropexec.
RUN chmod -R a+rX /p1

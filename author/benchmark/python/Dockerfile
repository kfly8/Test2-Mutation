FROM python:3.14-slim@sha256:6d1ef73b35eb9aa9e2e268517bc82e2e8ec7a74dbac397b46c70b020331084d0
WORKDIR /calc
COPY requirements.txt ./
RUN pip install --quiet --no-cache-dir --root-user-action=ignore --require-hashes -r requirements.txt
COPY . .

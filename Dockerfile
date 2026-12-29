FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

# Base utilities
RUN apt-get update && apt-get install -y \
    curl \
    git \
    unzip \
    ca-certificates \
    sudo \
    less \
    jq \
    && rm -rf /var/lib/apt/lists/*

# Install AWS CLI v2 (architecture-aware)
RUN ARCH=$(uname -m) && \
    curl "https://awscli.amazonaws.com/awscli-exe-linux-${ARCH}.zip" -o "/tmp/awscliv2.zip" && \
    unzip -q /tmp/awscliv2.zip -d /tmp && \
    /tmp/aws/install && \
    rm -rf /tmp/aws /tmp/awscliv2.zip

# Disable AWS CLI paging into `less` by default
ENV AWS_PAGER=""

WORKDIR /workspace

# Copy helper scripts and make them executable
COPY scripts/ /workspace/scripts/
RUN chmod +x /workspace/scripts/*.sh

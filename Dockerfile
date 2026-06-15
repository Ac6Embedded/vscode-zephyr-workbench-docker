# syntax=docker/dockerfile:1
# VS Code + Workbench for Zephyr extension + Zephyr host tools, in VS Code's
# standard locations (no portable mode). The SDK and Zephyr sources are not baked in.

FROM ubuntu:24.04

ENV DEBIAN_FRONTEND=noninteractive

# Basic tools + GUI helper packages
RUN apt-get update && apt-get install -y --no-install-recommends \
    ca-certificates \
    curl \
    gpg \
    dbus-x11 \
    xauth \
    xdg-utils \
    git \
    sudo \
    && rm -rf /var/lib/apt/lists/*

# Add Microsoft's official VS Code repository
RUN mkdir -p /usr/share/keyrings \
    && curl -fsSL https://packages.microsoft.com/keys/microsoft.asc \
       | gpg --dearmor -o /usr/share/keyrings/microsoft.gpg \
    && chmod 644 /usr/share/keyrings/microsoft.gpg \
    && printf '%s\n' \
       'Types: deb' \
       'URIs: https://packages.microsoft.com/repos/code' \
       'Suites: stable' \
       'Components: main' \
       'Architectures: amd64,arm64,armhf' \
       'Signed-By: /usr/share/keyrings/microsoft.gpg' \
       > /etc/apt/sources.list.d/vscode.sources

# Install official VS Code desktop package
RUN apt-get update && apt-get install -y --no-install-recommends code \
    && rm -rf /var/lib/apt/lists/*

# Non-root user (matches `remoteUser` in .devcontainer/devcontainer.json)
RUN useradd -m -s /bin/bash dev \
    && echo "dev ALL=(ALL) NOPASSWD:ALL" > /etc/sudoers.d/dev \
    && chmod 0440 /etc/sudoers.d/dev

ENV ZEPHYR_WORKBENCH_EXT=Ac6.zephyr-workbench \
    DONT_PROMPT_WSL_INSTALL=1
# DONT_PROMPT_WSL_INSTALL: skip the `code` CLI's interactive WSL prompt (Docker
# Desktop runs in WSL2), which would otherwise hang the non-interactive build.

USER dev
WORKDIR /home/dev

# Install the extension (standard ~/.vscode/extensions), then run its installer with
# arg $HOME so the host tools land in ~/.zinstaller. Host tools only (CMake, Ninja,
# Python venv, dfu-util, ...); no SDK, no Zephyr sources.
RUN code --no-sandbox --install-extension "$ZEPHYR_WORKBENCH_EXT" \
    && bash "$HOME"/.vscode/extensions/ac6.zephyr-workbench-*/scripts/hosttools/install.sh "$HOME"

# Put the host tools on PATH in interactive shells.
RUN echo '[ -f "$HOME/.zinstaller/env.sh" ] && . "$HOME/.zinstaller/env.sh"' >> ~/.bashrc

# Standalone: launch the VS Code GUI (needs an X11 display from the host). Ignored in
# Dev Container mode, where VS Code connects to a server it injects.
CMD ["code", "--no-sandbox", "--disable-gpu"]

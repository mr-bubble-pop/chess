FROM debian:bookworm-slim

ARG USERNAME=dev
ARG USER_UID=1000
ARG USER_GID=1000

# Pin matching Godot 4.7.2-stable + Android SDK/NDK + Emscripten + Stockfish versions.
# Godot 4.7.2 is natively supported by godot-rust (gdext 0.5.x `api-4-7`) and godot-cpp.
ARG GODOT_VERSION=4.7.2
ARG GODOT_RELEASE_TAG=4.7.2-stable
ARG ANDROID_CMDLINE_TOOLS_REV=13114758
ARG ANDROID_PLATFORM=android-36
ARG ANDROID_BUILD_TOOLS=36.1.0
ARG ANDROID_NDK_VERSION=29.0.14206865
ARG ANDROID_CMAKE_VERSION=3.22.1
ARG EMSDK_VERSION=4.0.11
ARG STOCKFISH_TAG=sf_19

ENV DEBIAN_FRONTEND=noninteractive \
    LANG=C.UTF-8 \
    LC_ALL=C.UTF-8 \
    GODOT_VERSION=${GODOT_VERSION} \
    JAVA_HOME=/usr/lib/jvm/java-17-openjdk-amd64 \
    ANDROID_HOME=/opt/android-sdk \
    ANDROID_SDK_ROOT=/opt/android-sdk \
    ANDROID_NDK_ROOT=/opt/android-sdk/ndk/${ANDROID_NDK_VERSION} \
    EMSDK=/opt/emsdk \
    CHESS_VENV=/opt/chess-venv

# Install core CLI tools, C/C++ native + MinGW-w64 (Windows) cross-compilers,
# OpenJDK 17 (Android export), headless Xvfb + Mesa + Chromium (smoke testing),
# Python 3 (chess analysis / ONNX / GDScript lint), and isolated keyring support.
# Intentionally omit sudo to prevent privilege escalation inside the container.
RUN apt-get update && apt-get install -y --no-install-recommends \
    bash-completion \
    build-essential \
    ca-certificates \
    chromium \
    clang \
    cmake \
    curl \
    dbus \
    file \
    fonts-liberation \
    git \
    gnome-keyring \
    jq \
    less \
    libasound2 \
    libcap2-bin \
    libclang-dev \
    libfontconfig1 \
    libgbm1 \
    libgl1 \
    libgl1-mesa-dri \
    libsecret-tools \
    libssl-dev \
    libvulkan1 \
    libx11-6 \
    libxcursor1 \
    libxi6 \
    libxinerama1 \
    libxrandr2 \
    lld \
    mesa-vulkan-drivers \
    mingw-w64 \
    ninja-build \
    openjdk-17-jdk-headless \
    pkg-config \
    procps \
    python3 \
    python3-pip \
    python3-venv \
    ripgrep \
    scons \
    unzip \
    xvfb \
    xz-utils \
    zip \
    && rm -rf /var/lib/apt/lists/* \
    && setcap -r /usr/bin/gnome-keyring-daemon 2>/dev/null || true \
    && find / -xdev -perm /6000 -type f -exec chmod a-s {} + 2>/dev/null || true

# Install Godot 4 Linux binary into /usr/local/bin/godot (read-only for dev user).
RUN mkdir -p /tmp/godot-install \
    && curl -fsSL "https://github.com/godotengine/godot-builds/releases/download/${GODOT_RELEASE_TAG}/Godot_v${GODOT_RELEASE_TAG}_linux.x86_64.zip" \
        -o /tmp/godot-install/godot.zip \
    && unzip -q /tmp/godot-install/godot.zip -d /tmp/godot-install \
    && install -m 0755 "/tmp/godot-install/Godot_v${GODOT_RELEASE_TAG}_linux.x86_64" /usr/local/bin/godot \
    && rm -rf /tmp/godot-install

# Install Stockfish (universal x86-64 Linux binary) for engine benchmarking,
# game-review prototyping, opening evaluation, and sparring tests.
RUN mkdir -p /tmp/stockfish-install \
    && curl -fsSL "https://github.com/official-stockfish/Stockfish/releases/download/${STOCKFISH_TAG}/stockfish-linux-x86-64-universal.tar.gz" \
        -o /tmp/stockfish-install/stockfish.tar.gz \
    && tar -xzf /tmp/stockfish-install/stockfish.tar.gz -C /tmp/stockfish-install \
    && SF_BIN="$(find /tmp/stockfish-install -type f -executable -name 'stockfish*' | head -n 1)" \
    && test -n "${SF_BIN}" \
    && install -m 0755 "${SF_BIN}" /usr/local/bin/stockfish \
    && rm -rf /tmp/stockfish-install

# Install Android SDK + NDK matching Godot 4.7.2-stable into /opt/android-sdk.
RUN mkdir -p "${ANDROID_SDK_ROOT}/cmdline-tools" /tmp/android-tools \
    && curl -fsSL "https://dl.google.com/android/repository/commandlinetools-linux-${ANDROID_CMDLINE_TOOLS_REV}_latest.zip" \
        -o /tmp/android-tools/cmdline-tools.zip \
    && unzip -q /tmp/android-tools/cmdline-tools.zip -d /tmp/android-tools \
    && mv /tmp/android-tools/cmdline-tools "${ANDROID_SDK_ROOT}/cmdline-tools/latest" \
    && rm -rf /tmp/android-tools \
    && yes | "${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin/sdkmanager" --sdk_root="${ANDROID_SDK_ROOT}" --licenses >/dev/null \
    && "${ANDROID_SDK_ROOT}/cmdline-tools/latest/bin/sdkmanager" --sdk_root="${ANDROID_SDK_ROOT}" \
        "platform-tools" \
        "platforms;${ANDROID_PLATFORM}" \
        "build-tools;${ANDROID_BUILD_TOOLS}" \
        "ndk;${ANDROID_NDK_VERSION}" \
        "cmake;${ANDROID_CMAKE_VERSION}" \
    && chmod -R a+rX "${ANDROID_SDK_ROOT}"

# Install Emscripten SDK (pinned to match Godot 4.7.2 Web export templates) into /opt/emsdk.
RUN git clone --depth 1 https://github.com/emscripten-core/emsdk.git "${EMSDK}" \
    && "${EMSDK}/emsdk" install "${EMSDK_VERSION}" \
    && "${EMSDK}/emsdk" activate "${EMSDK_VERSION}" \
    && chmod -R a+rX "${EMSDK}"

# Create a read-only Python venv with chess tooling, ONNX runtime, and GDScript lint/format.
RUN python3 -m venv "${CHESS_VENV}" \
    && "${CHESS_VENV}/bin/pip" install --no-cache-dir --upgrade pip \
    && "${CHESS_VENV}/bin/pip" install --no-cache-dir \
        python-chess \
        numpy \
        onnx \
        onnxruntime \
        gdtoolkit \
    && chmod -R a+rX "${CHESS_VENV}"

# Create unprivileged developer user and pre-create volume mount + config directories.
RUN groupadd --gid "${USER_GID}" "${USERNAME}" \
    && useradd --uid "${USER_UID}" --gid "${USER_GID}" -m -s /bin/bash "${USERNAME}" \
    && mkdir -p \
        /workspace \
        "/home/${USERNAME}/.android" \
        "/home/${USERNAME}/.cache/emscripten" \
        "/home/${USERNAME}/.cargo/registry" \
        "/home/${USERNAME}/.cargo/git" \
        "/home/${USERNAME}/.config/godot" \
        "/home/${USERNAME}/.gemini/antigravity-cli" \
        "/home/${USERNAME}/.gradle" \
        "/home/${USERNAME}/.local/bin" \
        "/home/${USERNAME}/.local/share/godot/export_templates/${GODOT_VERSION}.stable" \
        "/home/${USERNAME}/.local/share/keyrings" \
    && chmod 700 "/home/${USERNAME}/.local/share/keyrings" \
    && chown -R "${USER_UID}:${USER_GID}" /workspace "/home/${USERNAME}"

# Install official Godot 4 export templates (Linux, Windows, Android, Web).
RUN mkdir -p /tmp/godot-templates \
    && curl -fsSL "https://github.com/godotengine/godot-builds/releases/download/${GODOT_RELEASE_TAG}/Godot_v${GODOT_RELEASE_TAG}_export_templates.tpz" \
        -o /tmp/godot-templates/templates.tpz \
    && unzip -q /tmp/godot-templates/templates.tpz -d /tmp/godot-templates \
    && mv /tmp/godot-templates/templates/* "/home/${USERNAME}/.local/share/godot/export_templates/${GODOT_VERSION}.stable/" \
    && rm -rf /tmp/godot-templates \
    && chown -R "${USER_UID}:${USER_GID}" "/home/${USERNAME}/.local/share/godot"

# Install container-local keyring bootstrap, post-create script, Web export COOP/COEP server,
# and login-shell PATH setup (all owned by root, read-only for dev user).
COPY --chown=root:root ensure-keyring.sh /usr/local/bin/ensure-keyring.sh
COPY --chown=root:root post-create.sh /usr/local/bin/post-create.sh
COPY --chown=root:root serve-godot-web.py /usr/local/bin/serve-godot-web
COPY --chown=root:root agy-settings.json /etc/antigravity-cli/default-settings.json
COPY --chown=${USER_UID}:${USER_GID} agy-settings.json /home/${USERNAME}/.gemini/antigravity-cli/settings.json

RUN chmod 0755 /usr/local/bin/ensure-keyring.sh /usr/local/bin/post-create.sh /usr/local/bin/serve-godot-web \
    && printf '%s\n' \
        'export JAVA_HOME="/usr/lib/jvm/java-17-openjdk-amd64"' \
        'export ANDROID_HOME="/opt/android-sdk"' \
        'export ANDROID_SDK_ROOT="/opt/android-sdk"' \
        "export ANDROID_NDK_ROOT=\"${ANDROID_NDK_ROOT}\"" \
        'export ANDROID_USER_HOME="${HOME}/.android"' \
        'export EMSDK="/opt/emsdk"' \
        'export EM_CACHE="${HOME}/.cache/emscripten"' \
        'export PATH="${HOME}/.cargo/bin:${HOME}/.local/bin:${HOME}/.gemini/antigravity/bin:/opt/chess-venv/bin:/opt/emsdk:/opt/emsdk/upstream/emscripten:/opt/android-sdk/cmdline-tools/latest/bin:/opt/android-sdk/platform-tools:${PATH}"' \
        > /etc/profile.d/chess-devcontainer-path.sh \
    && chmod 0644 /etc/profile.d/chess-devcontainer-path.sh \
    && printf '%s\n' \
        '' \
        '# Load chess devcontainer toolchains (Rust, Godot, Emscripten, Android SDK, chess venv, agy)' \
        'if [ -f /etc/profile.d/chess-devcontainer-path.sh ]; then' \
        '  . /etc/profile.d/chess-devcontainer-path.sh' \
        'fi' \
        '# Ensure isolated container-local D-Bus and keyring are running for agy OAuth persistence' \
        'if [ -x /usr/local/bin/ensure-keyring.sh ]; then' \
        '  /usr/local/bin/ensure-keyring.sh' \
        'fi' \
        >> "/home/${USERNAME}/.bashrc" \
    && chown "${USER_UID}:${USER_GID}" "/home/${USERNAME}/.bashrc"

# Pre-configure Cargo cross-linkers for Windows (MinGW-w64) and Android (NDK clang).
RUN printf '%s\n' \
        '[target.x86_64-pc-windows-gnu]' \
        'linker = "x86_64-w64-mingw32-gcc"' \
        'ar = "x86_64-w64-mingw32-ar"' \
        '' \
        '[target.aarch64-linux-android]' \
        "linker = \"${ANDROID_NDK_ROOT}/toolchains/llvm/prebuilt/linux-x86_64/bin/aarch64-linux-android24-clang\"" \
        "ar = \"${ANDROID_NDK_ROOT}/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-ar\"" \
        '' \
        '[target.armv7-linux-androideabi]' \
        "linker = \"${ANDROID_NDK_ROOT}/toolchains/llvm/prebuilt/linux-x86_64/bin/armv7a-linux-androideabi24-clang\"" \
        "ar = \"${ANDROID_NDK_ROOT}/toolchains/llvm/prebuilt/linux-x86_64/bin/llvm-ar\"" \
        > "/home/${USERNAME}/.cargo/config.toml" \
    && chown "${USER_UID}:${USER_GID}" "/home/${USERNAME}/.cargo/config.toml"

USER ${USERNAME}
WORKDIR /workspace

ENV HOME="/home/${USERNAME}" \
    ANDROID_USER_HOME="/home/${USERNAME}/.android" \
    EM_CACHE="/home/${USERNAME}/.cache/emscripten" \
    CARGO_HOME="/home/${USERNAME}/.cargo" \
    RUSTUP_HOME="/home/${USERNAME}/.rustup" \
    PLAYWRIGHT_SKIP_BROWSER_DOWNLOAD="1" \
    PLAYWRIGHT_CHROMIUM_EXECUTABLE_PATH="/usr/bin/chromium" \
    CHROME_BIN="/usr/bin/chromium" \
    XDG_RUNTIME_DIR="/tmp/runtime-${USERNAME}" \
    DBUS_SESSION_BUS_ADDRESS="unix:path=/tmp/runtime-${USERNAME}/bus" \
    PATH="/home/${USERNAME}/.cargo/bin:/home/${USERNAME}/.local/bin:/home/${USERNAME}/.gemini/antigravity/bin:/opt/chess-venv/bin:/opt/emsdk:/opt/emsdk/upstream/emscripten:/opt/android-sdk/cmdline-tools/latest/bin:/opt/android-sdk/platform-tools:/usr/local/sbin:/usr/local/bin:/usr/sbin:/usr/bin:/sbin:/bin"

# Install Rust (stable for Linux/Windows/Android + nightly with rust-src for gdext Web WASM).
RUN curl --proto '=https' --tlsv1.2 -fsSL https://sh.rustup.rs | sh -s -- -y --default-toolchain stable --profile minimal \
    && rustup component add clippy rustfmt \
    && rustup target add \
        x86_64-unknown-linux-gnu \
        x86_64-pc-windows-gnu \
        aarch64-linux-android \
        armv7-linux-androideabi \
        wasm32-unknown-unknown \
    && rustup toolchain install nightly --profile minimal --component rust-src \
    && rustup target add --toolchain nightly wasm32-unknown-emscripten

# Install Google Antigravity CLI (agy) as the unprivileged user.
RUN curl -fsSL https://antigravity.google/cli/install.sh | bash \
    && command -v agy

CMD ["bash"]

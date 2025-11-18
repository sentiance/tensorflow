FROM ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive

# --- Install system deps ---
RUN apt-get update && apt-get install -y \
    git curl wget unzip zip python3 python3-pip openjdk-11-jdk \
    build-essential pkg-config \
    && rm -rf /var/lib/apt/lists/*

# --- Install Bazelisk ---
RUN curl -L https://github.com/bazelbuild/bazelisk/releases/latest/download/bazelisk-linux-amd64 \
    -o /usr/local/bin/bazel && chmod +x /usr/local/bin/bazel

# --- Android SDK root ---
ENV ANDROID_HOME=/opt/android-sdk
ENV ANDROID_SDK_ROOT=/opt/android-sdk
ENV PATH=$PATH:$ANDROID_HOME/cmdline-tools/latest/bin:$ANDROID_HOME/platform-tools

RUN mkdir -p $ANDROID_HOME

# --- Download Android command-line tools ---
RUN cd /opt && \
    wget https://dl.google.com/android/repository/commandlinetools-linux-9477386_latest.zip -O cmdtools.zip && \
    unzip cmdtools.zip -d /opt/cmdline-tools-temp && \
    rm cmdtools.zip && \
    mkdir -p $ANDROID_HOME/cmdline-tools/latest && \
    mv /opt/cmdline-tools-temp/cmdline-tools/* $ANDROID_HOME/cmdline-tools/latest/ && \
    rm -rf /opt/cmdline-tools-temp

# Verify sdkmanager exists
RUN ls -l $ANDROID_HOME/cmdline-tools/latest/bin

# Accept licenses
RUN yes | sdkmanager --sdk_root=$ANDROID_HOME --licenses

# --- Install Android components ---
RUN sdkmanager --sdk_root=$ANDROID_HOME \
    "platforms;android-30" \
    "build-tools;31.0.0" \
    "ndk;25.0.8775105" \
    "platform-tools"

ENV ANDROID_NDK_HOME=$ANDROID_HOME/ndk/25.0.8775105
ENV PATH=$PATH:$ANDROID_NDK_HOME

# --- Preconfigure TensorFlow build (non-interactive ./configure) ---

ENV PYTHON_BIN_PATH=/usr/bin/python3
ENV PYTHON_LIB_PATH=/usr/lib/python3/dist-packages
ENV TF_NEED_ROCM=0
ENV TF_NEED_CUDA=0
ENV TF_NEED_CLANG=0
ENV TF_ENABLE_XLA=0
ENV TF_DOWNLOAD_CLANG=0

# Use GCC
ENV CC_OPT_FLAGS="-Wno-sign-compare"

# Android-specific configuration
ENV TF_SET_ANDROID_WORKSPACE=1
ENV ANDROID_HOME=/opt/android-sdk
ENV ANDROID_SDK_HOME=/opt/android-sdk
ENV ANDROID_NDK_HOME=/opt/android-sdk/ndk/25.0.8775105
ENV ANDROID_NDK_API_LEVEL=21
ENV ANDROID_API_LEVEL=30
ENV ANDROID_BUILD_TOOLS_VERSION=31.0.0


WORKDIR /tensorflow
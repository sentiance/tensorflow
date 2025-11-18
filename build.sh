#!/usr/bin/env bash
set -e

TF_DIR=$1
if [ -z "$TF_DIR" ]; then
  echo "Usage: $0 /path/to/tensorflow"
  exit 1
fi

docker build --platform=linux/amd64 -t tflite-android . || {
    echo "Docker build failed."
    exit 1
}

docker volume create tfl-bazel-cache || {
    echo "Docker volume creation failed."
    exit 1
}

# Add the following bazel build options for an ASan enabled library. You'll need to separately supply
# the ASan dynamic library at rutime (search in the ndk for libclang_rt.asan-aarch64-android.so and
# libclang_rt.asan-arm-android.so).
#
# --copt=-fsanitize=address \
# --copt=-fsanitize-recover=address \
# --copt=-g \
# --copt=-fno-omit-frame-pointer \

docker run --platform=linux/amd64 --rm -it \
	-v $TF_DIR:/tensorflow -v tfl-bazel-cache:/root/.cache/bazel \
	tflite-android bash -c "
	    ./configure &&
	    bazel build -c opt --cxxopt=--std=c++17 --config=android_arm64 \
	      --fat_apk_cpu=x86,x86_64,arm64-v8a,armeabi-v7a \
	      --define=android_dexmerger_tool=d8_dexmerger \
	      --define=android_incremental_dexing_tool=d8_dexbuilder \
	      //tensorflow/lite/java:tensorflow-lite &&
	      mkdir -p /tensorflow/out/ && cp bazel-bin/tensorflow/lite/java/tensorflow-lite.aar /tensorflow/out/
	  " || {
    echo "bazel build failed."
    exit 1
}

echo "Build successful. The AAR file is located in the 'out' directory inside the TensorFlow source directory."

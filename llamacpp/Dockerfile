# =============================================================================
# llama.cpp (HIP/ROCm backend) built natively for the AMD Radeon AI PRO R9700
# Target: gfx1201 (RDNA4 / Navi 48)
#
# Why build from source instead of a prebuilt image:
#   gfx1201 is new. Most prebuilt llama.cpp ROCm images ship kernels only up to
#   gfx1100/gfx1151. Compiling with -DGPU_TARGETS=gfx1201 guarantees native
#   kernels (no HSA_OVERRIDE hacks, no silent CPU fallback).
# =============================================================================

# Match this to the ROCm version on your WSL HOST as closely as possible — the
# host's librocdxg.so (mounted at runtime) must be ABI-compatible with the
# container's ROCm runtime. The R9700 is officially supported on WSL from
# ROCm 7.2.1. Confirmed-working bases for gfx1201 include 7.0.2-complete.
# Verify the exact tag on Docker Hub: docker.io/rocm/dev-ubuntu-24.04
ARG ROCM_IMAGE=rocm/dev-ubuntu-24.04:7.2-complete
FROM ${ROCM_IMAGE}

ARG GPU_TARGETS=gfx1201
ARG LLAMA_CPP_REF=master

ENV DEBIAN_FRONTEND=noninteractive \
    ROCM_PATH=/opt/rocm \
    HIP_PATH=/opt/rocm \
    HIP_PLATFORM=amd \
    PATH=/opt/rocm/bin:${PATH}

RUN apt-get update && apt-get install -y --no-install-recommends \
        git cmake build-essential libssl-dev curl ca-certificates \
    && rm -rf /var/lib/apt/lists/*

WORKDIR /opt
RUN git clone https://github.com/ggml-org/llama.cpp.git \
    && cd llama.cpp && git checkout ${LLAMA_CPP_REF}

WORKDIR /opt/llama.cpp
# GGML_HIP=ON              -> ROCm/HIP backend (current flag; replaces old LLAMA_HIPBLAS)
# GPU_TARGETS=gfx1201      -> compile RDNA4 kernels natively
# GGML_HIP_ROCWMMA_FATTN   -> use RDNA4's WMMA matrix units for flash attention
#                            (needs rocWMMA headers; present in the -complete base)
# LLAMA_OPENSSL=ON         -> HTTPS support for -hf model pulls (cpp-httplib +
#                            OpenSSL). Requires libssl-dev at configure time —
#                            if missing, cmake only warns and silently builds
#                            without HTTPS, which fails at runtime instead
#                            (`error: HTTPS is not supported`). LLAMA_CURL is
#                            deprecated/ignored upstream; libcurl is no longer
#                            used for downloads.
RUN HIPCXX="$(hipconfig -l)/clang" HIP_PATH="$(hipconfig -R)" \
    cmake -S . -B build \
        -DGGML_HIP=ON \
        -DGPU_TARGETS=${GPU_TARGETS} \
        -DGGML_HIP_ROCWMMA_FATTN=ON \
        -DLLAMA_OPENSSL=ON \
        -DCMAKE_BUILD_TYPE=Release \
    && cmake --build build --config Release -j"$(nproc)"

ENV PATH=/opt/llama.cpp/build/bin:${PATH}

EXPOSE 8080
ENTRYPOINT ["llama-server"]

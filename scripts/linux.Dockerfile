FROM ubuntu:22.04
ARG BLOOD
RUN apt-get update -qq && DEBIAN_FRONTEND=noninteractive apt-get install -y -qq --no-install-recommends \
    curl ca-certificates git unzip xz-utils patchelf cmake make g++ gnupg pkg-config dpkg-dev \
    libpipewire-0.3-dev libgstreamer1.0-dev libgstreamer-plugins-base1.0-dev libgdk-pixbuf-2.0-dev libpango1.0-dev \
    libegl-dev libopengl-dev libsoup-3.0-dev libssl-dev libwayland-dev libxkbcommon-dev libxcb1-dev libxcb-randr0-dev \
    libfreetype-dev libharfbuzz-dev libfontconfig-dev
# The Clang of 22.04 is older than Blood takes.
RUN curl -fsSL https://apt.llvm.org/llvm-snapshot.gpg.key | gpg --dearmor -o /usr/share/keyrings/llvm.gpg \
    && echo "deb [signed-by=/usr/share/keyrings/llvm.gpg] https://apt.llvm.org/jammy/ llvm-toolchain-jammy-20 main" >/etc/apt/sources.list.d/llvm.list \
    && apt-get update -qq && apt-get install -y -qq --no-install-recommends clang-20 lld-20 \
    && ln -s clang-20 /usr/bin/clang && ln -s ld.lld-20 /usr/bin/ld.lld
COPY wgpu.sh /tmp/wgpu.sh
RUN sh /tmp/wgpu.sh
# The commit of the tag of Blood whose installer this is.
RUN curl -fsSL -o /tmp/blood.sh https://raw.githubusercontent.com/anomalyco/blood/427981f4d5a53da52eaa1f70b75170bd23c2de46/tools/install/install.sh \
    && sh /tmp/blood.sh --version "$BLOOD"
ENV PATH=/root/.blood/bin:$PATH
WORKDIR /bloodcast

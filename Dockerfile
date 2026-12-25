FROM debian:trixie-slim AS base

RUN apt-get update && apt-get install -y --no-install-recommends locales-all && \
    rm -rf /var/lib/apt/lists/*

ENV LANG=en_US.UTF-8
ENV LC_ALL=en_US.UTF-8


ENV DEBIAN_FRONTEND=noninteractive

RUN apt-get update && \
  apt-get install -y --no-install-recommends \
      # Base utilities and dev tools
      apt-utils \
      bash \
      build-essential \
      ca-certificates \
      curl \
      wget \
      git \
      gnupg \
      pinentry-curses \
      gcc \
      g++ \
      make \
      sudo \
      nano \
      zip \
      unzip \
      htop \
      lsof \
      strace \
      man \
      less \
      procps \
      lsb-release \
      xz-utils \
      zlib1g-dev \
      netbase \
      dpkg-dev \
      sqlite3 \
      libpq-dev \
      # LLVM for GHC's -fllvm. GHC 9.12 takes versions 13 to 19.
      llvm \
      # Tools for C
      clang \
      lldb \
      lld \
      clangd \
      # Haskell and system-level deps
      libffi-dev \
      libgmp-dev \
      libnuma-dev \
      libtinfo-dev \
      libc6-dev \
      # Extra runtime deps
      libffi8 \
      libgmp10 \
      libicu-dev \
      libncurses-dev \
      libnuma1 \
      pkg-config \
      # GUI & VNC
      xfce4 \
      xfce4-goodies \
      dbus-x11 \
      tigervnc-standalone-server \
      tigervnc-common \
      tigervnc-tools \
      openssh-server \
      pandoc \
      # SDL2 + graphics/audio dev headers
      cmake \
      libsdl2-dev \
      libx11-dev \
      libxcursor-dev \
      libxi-dev \
      libxrandr-dev \
      libxss-dev \
      libgl1-mesa-dev \
      libasound2-dev \
      libpulse-dev \
      libudev-dev && \
  rm -rf /var/lib/apt/lists/*

RUN gpg --keyserver hkps://keyserver.ubuntu.com --recv-keys A6310ACC4672475C && \
    curl "https://awscli.amazonaws.com/awscli-exe-linux-$(uname -m).zip" -o "awscliv2.zip" && \
    curl "https://awscli.amazonaws.com/awscli-exe-linux-$(uname -m).zip.sig" -o awscliv2.sig && \
    gpg --verify awscliv2.sig awscliv2.zip && \
    unzip awscliv2.zip && \
    ./aws/install && \
    rm -rf awscliv2.zip awscliv2.sig aws

RUN curl -fsSL "https://github.com/99designs/aws-vault/releases/download/v7.2.0/aws-vault-linux-$(dpkg --print-architecture)" -o /usr/local/bin/aws-vault \
    && chmod +x /usr/local/bin/aws-vault

FROM base AS setup 

SHELL ["/bin/bash", "-c"]
RUN mkdir -p /run/sshd

FROM setup AS tooling

ENV BOOTSTRAP_HASKELL_NONINTERACTIVE=yes \
    BOOTSTRAP_HASKELL_NO_UPGRADE=yes \
    BOOTSTRAP_HASKELL_MINIMAL=yes \
    GHCUP_INSTALL_BASE_PREFIX=/opt

# Install GHCup to /opt/ghcup
RUN curl --proto '=https' --tlsv1.2 -sSf https://get-ghcup.haskell.org | sh

# Set PATH to include GHCup binaries
ENV PATH="/opt/.ghcup/bin:$PATH"

# Install GHC, Cabal, Stack, and HLS
ARG GHC_VERSION="9.12.4"
RUN ghcup install ghc "${GHC_VERSION}" --set
RUN ghcup install cabal recommended --set
RUN ghcup install stack recommended --set
RUN ghcup install hls recommended --set

RUN ln -s /opt/.ghcup/bin/* /usr/local/bin/

FROM tooling AS packages

# Set defaults for stack for every user.
RUN mkdir -p /etc/stack && \
    printf 'install-ghc: false\nsystem-ghc: true\n' > /etc/stack/config.yaml

# Install Haskell packages with Stack, outside the home folder: a home folder that is kept would hide newer ones.
# haskell-debug-adapter does not compile with the newer hie-bios of this Stackage set.
RUN stack --stack-root /opt/stack install --local-bin-path /usr/local/bin --resolver lts-25.2 --compiler ghc-${GHC_VERSION} \
    haskell-dap \
    ghci-dap \
    haskell-debug-adapter \
    hie-bios-0.18.0 \
    hlint \
    apply-refact \
    stylish-haskell \
    ormolu && \
  rm -rf /opt/stack/pantry

# Stackage has no hoogle for this GHC, so it comes from Hackage.
RUN cabal update && \
  cabal --store-dir=/opt/cabal install hoogle --installdir=/usr/local/bin --install-method=copy && \
  rm -rf ~/.cache/cabal

COPY --chmod=755 devserver /usr/local/bin/devserver

LABEL org.opencontainers.image.source=https://github.com/thewillyP/haskell-devenv \
    org.opencontainers.image.url=https://github.com/thewillyP/haskell-devenv \
    org.opencontainers.image.title=haskell-devenv \
    org.opencontainers.image.description="Haskell development environment with a desktop for Docker and Singularity"

CMD ["bash"]

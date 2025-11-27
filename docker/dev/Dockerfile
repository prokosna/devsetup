FROM ubuntu:24.04

# Basic packages for development
RUN apt update && apt install -y \
	git \
	vim-gtk3 \
	curl \
	wget \
	htop \
	tree \
	ca-certificates \
	build-essential \
	zsh \
	fonts-powerline \
	software-properties-common \
	locales \
	&& rm -rf /var/lib/apt/lists/*
RUN update-alternatives --set editor $(which vim.gtk3)

# Setup locale
RUN locale-gen en_US.UTF-8
ENV LANG=en_US.UTF-8 \
    LANGUAGE=en_US:en \
    LC_ALL=en_US.UTF-8

# Docker Engine
RUN install -m 0755 -d /etc/apt/keyrings && \
    curl -fsSL https://download.docker.com/linux/ubuntu/gpg -o /etc/apt/keyrings/docker.asc && \
	chmod a+r /etc/apt/keyrings/docker.asc &&\
	. /etc/os-release && \
    printf "Types: deb\nURIs: https://download.docker.com/linux/ubuntu\nSuites: ${UBUNTU_CODENAME:-$VERSION_CODENAME}\nComponents: stable\nSigned-By: /etc/apt/keyrings/docker.asc\n" \
    > /etc/apt/sources.list.d/docker.sources
RUN apt update && apt install -y \
    docker-ce \
	docker-ce-cli \
	containerd.io \
	docker-buildx-plugin \
	docker-compose-plugin \
	&& rm -rf /var/lib/apt/lists/*

# Python
RUN add-apt-repository ppa:deadsnakes/ppa -y && \
    apt update && \
	apt install -y \
	python3.11 python3.11-venv \
	python3.12 python3.12-venv \
	&& rm -rf /var/lib/apt/lists/*

# Go
RUN wget https://go.dev/dl/go1.25.4.linux-amd64.tar.gz && \
    tar -C /usr/local -xzf go1.25.4.linux-amd64.tar.gz && \
	rm go1.25.4.linux-amd64.tar.gz

# Setup user and group which are the same as the host
ARG UID
ARG GID
ARG USER_NAME
ARG GROUP_NAME
ARG DOCKER_GID
RUN (getent passwd ${UID} && userdel -r $(getent passwd ${UID} | cut -d: -f1)) || true && \
    (getent group ${GID} && groupdel $(getent group ${GID} | cut -d: -f1)) || true && \
    groupadd -g $GID ${GROUP_NAME} && \
    groupdel docker && \
    groupadd -g ${DOCKER_GID} docker && \
    useradd -m -s /bin/bash -u ${UID} -g ${GID} -G docker ${USER_NAME}
USER ${USER_NAME}
WORKDIR /workspace

# zsh
RUN sh -c "$(curl -fsSL https://raw.githubusercontent.com/ohmyzsh/ohmyzsh/master/tools/install.sh)" "" --unattended && \
	git clone https://github.com/zsh-users/zsh-autosuggestions ~/.oh-my-zsh/custom/plugins/zsh-autosuggestions && \
	git clone https://github.com/zsh-users/zsh-syntax-highlighting.git ~/.oh-my-zsh/custom/plugins/zsh-syntax-highlighting && \
    curl -fsSL https://raw.githubusercontent.com/prokosna/devsetup/refs/heads/master/zshrc -o ~/.zshrc

# PATH
RUN echo 'export PATH=$PATH:/usr/local/go/bin' >> ~/.bashrc

# pnpm (Node.js)
RUN wget -qO- https://get.pnpm.io/install.sh | ENV="$HOME/.bashrc" SHELL="$(which bash)" bash -

# Rust (Cargo)
RUN curl --proto '=https' --tlsv1.2 -sSf https://sh.rustup.rs | sh -s -- -y

# Setup zsh in .bashrc
RUN echo 'exec zsh' >> ~/.bashrc

CMD ["bash"]

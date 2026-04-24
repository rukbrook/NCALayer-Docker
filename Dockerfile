FROM --platform=linux/amd64 ubuntu:22.04

ENV DEBIAN_FRONTEND=noninteractive
ENV DISPLAY=:1
ENV _JAVA_AWT_WM_NONREPARENTING=1
ENV LANG=ru_RU.UTF-8
ENV LC_ALL=ru_RU.UTF-8
ENV JAVA_TOOL_OPTIONS="-Dfile.encoding=UTF-8 -Dsun.stdout.encoding=UTF-8"

RUN apt-get update && apt-get install -y \
    xfce4 \
    xfce4-terminal \
    tigervnc-standalone-server \
    tigervnc-common \
    dbus-x11 \
    libgtk-3-0 \
    libxtst6 \
    xxd \
    wget \
    curl \
    vim \
    fonts-dejavu \
    fonts-freefont-ttf \
    fonts-noto \
    locales \
    ca-certificates \
    xz-utils \
    libdbus-glib-1-2 \
    libxt6 \
    expect \
    xdg-utils \
    libnss3-tools \
    wmctrl \
    xdotool \
    && locale-gen ru_RU.UTF-8 kk_KZ.UTF-8 \
    && update-locale LANG=ru_RU.UTF-8 \
    && rm -rf /var/lib/apt/lists/*

# Firefox 150 (x86_64, совместим с bundled amd64 JRE)
RUN curl --fail --show-error \
    "https://ftp.mozilla.org/pub/firefox/releases/150.0/linux-x86_64/en-US/firefox-150.0.tar.xz" \
    -o /tmp/firefox.tar.xz && \
    tar -xJf /tmp/firefox.tar.xz -C /opt/ && \
    ln -s /opt/firefox/firefox /usr/local/bin/firefox && \
    rm /tmp/firefox.tar.xz

RUN useradd -m -s /bin/bash ncauser && \
    echo "ncauser:ncapass" | chpasswd

USER ncauser
WORKDIR /home/ncauser

RUN mkdir -p ~/.vnc && \
    echo "ncapass" | vncpasswd -f > ~/.vnc/passwd && \
    chmod 600 ~/.vnc/passwd

COPY --chown=ncauser:ncauser ncalayer-dist/ /home/ncauser/ncalayer/
COPY --chown=ncauser:ncauser install-ncalayer.exp /home/ncauser/ncalayer/install-ncalayer.exp

RUN chmod +x /home/ncauser/ncalayer/ncalayer.sh && \
    chmod +x /home/ncauser/ncalayer/install-ncalayer.exp

# Устанавливаем NCALayer автоматически
RUN cd /home/ncauser/ncalayer && \
    expect install-ncalayer.exp

COPY --chown=ncauser:ncauser entrypoint.sh /home/ncauser/entrypoint.sh
RUN chmod +x /home/ncauser/entrypoint.sh

# Устанавливаем казахские корневые сертификаты в систему и Firefox
USER root
RUN mkdir -p /usr/local/share/certs /opt/firefox/distribution && \
    openssl x509 -inform DER -in /home/ncauser/ncalayer/additions/cert/root_rsa.cer \
        -out /usr/local/share/certs/root_rsa.pem && \
    openssl x509 -inform DER -in /home/ncauser/ncalayer/additions/cert/nca_rsa.cer \
        -out /usr/local/share/certs/nca_rsa.pem && \
    cp /usr/local/share/certs/root_rsa.pem /usr/local/share/ca-certificates/kz_root_rsa.crt && \
    cp /usr/local/share/certs/nca_rsa.pem /usr/local/share/ca-certificates/kz_nca_rsa.crt && \
    update-ca-certificates && \
    printf '{\n  "policies": {\n    "Certificates": {\n      "Install": [\n        "/usr/local/share/certs/root_rsa.pem",\n        "/usr/local/share/certs/nca_rsa.pem"\n      ]\n    }\n  }\n}\n' \
        > /opt/firefox/distribution/policies.json
USER ncauser

EXPOSE 5901

ENTRYPOINT ["/home/ncauser/entrypoint.sh"]
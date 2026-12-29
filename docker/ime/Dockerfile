# 本物の日本語入力を、Wineの中のOBSOS-jaへ通す試験環境 (docker/wine の上に作る)
FROM obsos-wine
USER root
RUN apt-get update && apt-get install -y --no-install-recommends openbox dbus dbus-x11 \
      fcitx5 fcitx5-mozc fcitx5-config-qt x11-xserver-utils procps \
 && rm -rf /var/lib/apt/lists/*
# ビルド前に、Meltypeの公式リリースの .deb をここへ置く
COPY meltype.deb /tmp/meltype.deb
RUN apt-get update && apt-get install -y --no-install-recommends /tmp/meltype.deb \
 && rm -rf /var/lib/apt/lists/*
USER obsos
ENV XMODIFIERS=@im=fcitx
RUN mkdir -p ~/.config/fcitx5/conf \
 && printf '[Groups/0]\nName=Default\nDefault Layout=us\nDefaultIM=keyboard-us\n\n[Groups/0/Items/0]\nName=keyboard-us\nLayout=\n\n[Groups/0/Items/1]\nName=mozc\nLayout=\n\n[Groups/0/Items/2]\nName=meltype\nLayout=\n\n[GroupOrder]\n0=Default\n' > ~/.config/fcitx5/profile \
 && printf 'UseOnTheSpot=True\n' > ~/.config/fcitx5/conf/xim.conf
COPY --chown=obsos:obsos ime.sh /usr/local/bin/
CMD ["sh", "/usr/local/bin/ime.sh"]

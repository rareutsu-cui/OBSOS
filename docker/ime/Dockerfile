# 本物の日本語入力を、Wineの中のOBSOS-jaへ通す試験環境 (docker/wine の上に作る)
FROM obsos-wine
USER root
RUN apt-get update && apt-get install -y --no-install-recommends openbox dbus dbus-x11 \
      ibus ibus-mozc gir1.2-ibus-1.0 python3-gi x11-xserver-utils procps \
 && rm -rf /var/lib/apt/lists/*
# ビルド前に、Meltypeの公式リリースの .deb をここへ置く
COPY meltype.deb /tmp/meltype.deb
RUN apt-get update && apt-get install -y --no-install-recommends /tmp/meltype.deb \
 && rm -rf /var/lib/apt/lists/*
USER obsos
# 利用者のPC(X11 + IBus、XMODIFIERS=@im=ibus)に合わせる
ENV XMODIFIERS=@im=ibus GTK_IM_MODULE=ibus QT_IM_MODULE=ibus
RUN mkdir -p ~/.config/mozc \
 && printf 'engines {\n  name : "mozc-jp"\n  longname : "Mozc"\n  layout : "default"\n  layout_variant : ""\n  layout_option : ""\n  rank : 80\n  symbol : "あ"\n}\nactive_on_launch: True\n' > ~/.config/mozc/ibus_config.textproto
COPY --chown=obsos:obsos ime.sh /usr/local/bin/
CMD ["sh", "/usr/local/bin/ime.sh"]

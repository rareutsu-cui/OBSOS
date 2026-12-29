# OBSOS-ja のWindows版をインストールして確かめるための、専用Wine環境
FROM debian:trixie-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      wine wine64 xvfb xauth x11-utils xdotool imagemagick \
      fonts-noto-cjk fonts-liberation fonts-wine python3-fonttools \
      libgl1 libgl1-mesa-dri libegl1 ca-certificates tini locales \
 && sed -i "s/^# *ja_JP.UTF-8/ja_JP.UTF-8/" /etc/locale.gen && locale-gen \
 && rm -rf /var/lib/apt/lists/*

RUN useradd -m -u 1000 obsos && mkdir -p /setup /out && chown obsos:obsos /out
USER obsos
ENV WINEPREFIX=/home/obsos/.wine \
    WINEARCH=win64 \
    WINEDEBUG=-all \
    WINEDLLOVERRIDES="mscoree,mshtml=" \
    LANG=ja_JP.UTF-8 \
    LC_ALL=ja_JP.UTF-8

COPY --chown=obsos:obsos fonts.py /usr/local/lib/fonts.py
# Wineの初期設定はイメージ作成時に済ませる
RUN xvfb-run -a sh -c 'wineboot -i && wineserver -w \
 && python3 /usr/local/lib/fonts.py "$WINEPREFIX/drive_c/windows/Fonts" \
 && wine regedit /S /tmp/fonts.reg && wineserver -w'

COPY --chown=obsos:obsos check.sh open.sh /usr/local/bin/
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["sh", "/usr/local/bin/check.sh"]

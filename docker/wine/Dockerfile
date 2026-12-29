# OBSOS-ja のWindows版を起動確認するための、専用Wine環境
FROM debian:trixie-slim

RUN apt-get update \
 && apt-get install -y --no-install-recommends \
      wine wine64 xvfb xauth x11-utils imagemagick \
      fonts-noto-cjk libgl1 libgl1-mesa-dri libegl1 \
      ca-certificates tini \
 && rm -rf /var/lib/apt/lists/*

RUN useradd -m -u 1000 obsos && mkdir -p /app /out && chown obsos:obsos /out
USER obsos
ENV WINEPREFIX=/home/obsos/.wine \
    WINEARCH=win64 \
    WINEDEBUG=-all \
    WINEDLLOVERRIDES="mscoree,mshtml=" \
    LANG=C.UTF-8

# Wineの初期設定はイメージ作成時に済ませる
RUN xvfb-run -a sh -c 'wineboot -i && wineserver -w'

COPY --chown=obsos:obsos check.sh /usr/local/bin/check.sh
ENTRYPOINT ["/usr/bin/tini", "--"]
CMD ["sh", "/usr/local/bin/check.sh"]

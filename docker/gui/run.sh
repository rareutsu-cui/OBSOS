#!/bin/sh
# 利用者のPCと同じ起動方法(ホストの画面 + 認証 + ネットワークなし)で窓が出るかを試す
set -u
export DISPLAY=:77 XAUTHORITY=$HOME/.Xauthority
touch "$XAUTHORITY"; xauth add "$(hostname)/unix:77" . "$(mcookie)"
Xvfb :77 -screen 0 1366x768x24 -auth "$XAUTHORITY" >/dev/null 2>&1 & sleep 2
openbox & sleep 1
chmod 644 "$XAUTHORITY"
xauth list
timeout 40 docker run --rm --name obsos-gui --network none --shm-size=1g \
  --hostname "$(hostname)" \
  -e DISPLAY -e XAUTHORITY=/tmp/.Xauthority -e XMODIFIERS=@im=ibus -e LIBGL_ALWAYS_SOFTWARE=1 \
  -v /tmp/.X11-unix:/tmp/.X11-unix:ro \
  -v "$XAUTHORITY":/tmp/.Xauthority:ro \
  -v "$PWD/app":/app:ro \
  obsos-wine wine /app/obsos.exe --swgl > gui.log 2>&1 &
sleep 28; mkdir -p out; import -window root out/gui.png; cut -c1-180 gui.log | head -40
xdotool search --onlyvisible --name OBSOS getwindowname
docker stop -t 2 obsos-gui
echo "== Wineの仮想デスクトップの中で開く"
docker run -d --name obsos-desk --network none --shm-size=1g \
  --hostname "$(hostname)" \
  -e DISPLAY -e XAUTHORITY=/tmp/.Xauthority -e XMODIFIERS=@im=ibus -e LIBGL_ALWAYS_SOFTWARE=1 \
  -v /tmp/.X11-unix:/tmp/.X11-unix:ro -v "$XAUTHORITY":/tmp/.Xauthority:ro -v "$PWD/app":/app:ro \
  obsos-wine wine explorer /desktop=OBSOS,1280x800 'Z:\app\obsos.exe' --swgl obsos://newtab
sleep 30
docker logs obsos-desk 2>&1 | grep -E '^browser' | tail -5 | cut -c1-160
xwininfo -root -tree | grep -i 'desktop\|obsos' | head
echo "running $(docker inspect -f '{{.State.Running}}' obsos-desk)"
docker stats --no-stream obsos-desk
import -window root /tmp/desk.png; convert /tmp/desk.png -colors 32 /tmp/desk8.png
echo DESK-BEGIN; base64 -w 200 /tmp/desk8.png; echo DESK-END
docker rm -f obsos-desk
echo "== GPUの準備で止まったとき(コンテナの最初のプロセスとして起動)"
docker run -d --name obsos-hang --network none --shm-size=1g \
  --hostname "$(hostname)" \
  -e DISPLAY -e XAUTHORITY=/tmp/.Xauthority -e XMODIFIERS=@im=ibus -e LIBGL_ALWAYS_SOFTWARE=1 \
  -v /tmp/.X11-unix:/tmp/.X11-unix:ro -v "$XAUTHORITY":/tmp/.Xauthority:ro -v "$PWD/app":/app:ro \
  obsos-wine wine /app/obsos.exe --env OBSOS_TEST_GPU_HANG=1 obsos://newtab
sleep 55
docker logs obsos-hang 2>&1 | grep -E 'gpu|renderer|title' | cut -c1-160
echo "windows: $(xdotool search --onlyvisible --name OBSOS | wc -l)"
xdotool search --onlyvisible --name OBSOS getwindowname
docker stats --no-stream obsos-hang
[ "$(docker inspect -f '{{.State.Running}}' obsos-hang)" = true ] && [ "$(xdotool search --onlyvisible --name OBSOS | wc -l)" = 1 ] && echo "OK   コンテナでも開き直せる" || echo "NG   コンテナでも開き直せる"
docker rm -f obsos-hang

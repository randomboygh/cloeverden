# The Cloeverden server in a container. This file comes with the Linux build: in the unpacked folder run
#   docker build -t cloeverden .
#   mkdir -p data && cp server.example.cfg data/server.cfg
#   docker run -d --name cloeverden --restart unless-stopped --user "$(id -u):$(id -g)" \
#     -p 7777:7777 -v "$PWD/data:/data" cloeverden
# The worlds and server.cfg are in data/. The guide: docs/SERVER.md in the repository.
FROM debian:stable-slim

# For the tunnel: cloudflared trusts the system's certificates.
COPY --from=alpine:3 /etc/ssl/certs/ca-certificates.crt /etc/ssl/certs/

WORKDIR /game
COPY *.x86_64 *.pck ./
COPY content ./content

# The server's commands come through the pipe /tmp/commands; "docker stop" sends "stop", so that the world is saved.
COPY --chmod=755 <<'SCRIPT' /usr/local/bin/cloeverden-server
#!/bin/sh
rm -f /tmp/commands
mkfifo /tmp/commands
exec 3<>/tmp/commands
trap 'echo stop >&3' TERM INT
/game/*.x86_64 --headless -- --server --config /data/server.cfg "$@" <&3 &
game=$!
# A signal ends the wait, not the server: it is waited for again until it is gone.
while kill -0 "$game" 2>/dev/null; do
	wait "$game"
	code=$?
done
exit "$code"
SCRIPT

ENV XDG_DATA_HOME=/data XDG_CONFIG_HOME=/tmp XDG_CACHE_HOME=/tmp
VOLUME /data
EXPOSE 7777
ENTRYPOINT ["cloeverden-server"]

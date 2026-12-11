#!/bin/sh
set -eu
if ! command -v chef-zero >/dev/null; then
  apt-get update
  DEBIAN_FRONTEND=noninteractive apt-get install -y ruby-dev build-essential curl
  gem install --no-document chef-zero
fi
cat > /etc/systemd/system/cinc-test-server.service <<EOF
[Unit]
Description=Chef Zero integration test server
After=network-online.target
Wants=network-online.target

[Service]
ExecStart=$(command -v chef-zero) --host 192.168.56.71 --port 8889 --generate-keys
Restart=on-failure

[Install]
WantedBy=multi-user.target
EOF
systemctl daemon-reload
systemctl enable --now cinc-test-server
curl -fsS --retry 20 --retry-connrefused http://192.168.56.71:8889/nodes >/dev/null

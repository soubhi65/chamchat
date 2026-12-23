#!/usr/bin/env bash
# ChamChat server setup for a fresh Ubuntu 24.04 (x86-64) VPS. Run as root.
# Installs: SMP message relay, XFTP file server, coturn call server.
# Safe to re-run: existing server identities and passwords are kept.
set -euo pipefail

DOMAIN=cham.chat
SMP_HOST=smp.$DOMAIN
XFTP_HOST=xftp.$DOMAIN
TURN_HOST=turn.$DOMAIN
XFTP_PORT=5443            # 443 belongs to the message relay, which shares this IP
SERVER_COUNTRY=DE         # country of the data centre
VERSION=v6.5.0
INSTALLER_SHA=53fcdb4ceab324316e2c4cda7e84dbbb344f32550a65975a7895425e5a1be757
SMP_SHA=f1e553d8ab7a687c44ffad927fd6774322ec0186f2f60b4f57e52788c92c246b
XFTP_SHA=24e5fe8645ba1dfe9af7aa3cd9d5019af88411ab54dfb4b8c93cadefa552d512
SUMMARY=/root/chamchat-servers.txt

[ "$(id -u)" = 0 ] || { echo "Run as root"; exit 1; }
umask 022
# Invitation pages, when their folder is next to this script
PAGES=$(cd "$(dirname "$0")/invite-page" 2>/dev/null && pwd || true)
cd /
export DEBIAN_FRONTEND=noninteractive

echo "== Packages"
apt-get -o DPkg::Lock::Timeout=300 update -q
apt-get -o DPkg::Lock::Timeout=300 install -y -q curl openssl ufw fail2ban unattended-upgrades certbot coturn dnsutils

echo "== SMP and XFTP $VERSION"
if [ ! -x /usr/local/bin/smp-server ] || [ ! -x /usr/local/bin/xftp-server ]; then
  work=$(mktemp -d)
  curl --proto '=https' --tlsv1.2 -sSfL -o "$work/install.sh" \
    https://raw.githubusercontent.com/simplex-chat/simplexmq/stable/install.sh
  echo "$INSTALLER_SHA  $work/install.sh" | sha256sum -c -
  echo 1 | VER=$VERSION sh "$work/install.sh" >/dev/null
  echo 2 | VER=$VERSION sh "$work/install.sh" >/dev/null
  if ! printf '%s  %s\n' "$SMP_SHA" /usr/local/bin/smp-server "$XFTP_SHA" /usr/local/bin/xftp-server | sha256sum -c -; then
    rm -f /usr/local/bin/smp-server /usr/local/bin/xftp-server
    exit 1
  fi
  rm -rf "$work"
fi

if [ ! -f /etc/opt/simplex/smp-server.ini ]; then
  su smp -c "smp-server init --yes --store-log --no-password --source-code \
    --fqdn=$SMP_HOST --own-domains=$DOMAIN --operator=ChamChat \
    --operator-website=https://$DOMAIN --hosting=Hostinger --server-country=$SERVER_COUNTRY" >/dev/null
fi

if [ ! -f /etc/opt/simplex-xftp/file-server.ini ]; then
  # 40% of the disk for files in transit; they expire after 48 hours
  quota=$(( $(df -BG --output=size / | tail -1 | tr -dc 0-9) * 40 / 100 ))
  su xftp -c "xftp-server init --store-log --fqdn=$XFTP_HOST -p /srv/xftp/ -q ${quota}gb" >/dev/null
  sed -i "s/^port = 443$/port = $XFTP_PORT/" /etc/opt/simplex-xftp/file-server.ini
  sed -i "s/^# source_code = /source_code = /" /etc/opt/simplex-xftp/file-server.ini
fi
grep -q "^port = $XFTP_PORT$" /etc/opt/simplex-xftp/file-server.ini

echo "== Call server"
[ -f /etc/turnserver.conf.dist ] || cp /etc/turnserver.conf /etc/turnserver.conf.dist
if ! grep -q '^# ChamChat' /etc/turnserver.conf; then
  turn_pass=$(openssl rand -hex 16)
  cat > /etc/turnserver.conf <<CONF
# ChamChat
listening-port=3478
tls-listening-port=5349
min-port=49152
max-port=65535
fingerprint
lt-cred-mech
user=chamchat:$turn_pass
server-name=$TURN_HOST
realm=$TURN_HOST
cert=/etc/coturn-certs/cert.pem
pkey=/etc/coturn-certs/key.pem
no-tlsv1
no-tlsv1_1
no-cli
no-multicast-peers
total-quota=300
syslog
# Never relay into this machine or private networks
denied-peer-ip=0.0.0.0-0.255.255.255
denied-peer-ip=10.0.0.0-10.255.255.255
denied-peer-ip=100.64.0.0-100.127.255.255
denied-peer-ip=127.0.0.0-127.255.255.255
denied-peer-ip=169.254.0.0-169.254.255.255
denied-peer-ip=172.16.0.0-172.31.255.255
denied-peer-ip=192.168.0.0-192.168.255.255
denied-peer-ip=::1
denied-peer-ip=fc00::-fdff:ffff:ffff:ffff:ffff:ffff:ffff:ffff
denied-peer-ip=fe80::-febf:ffff:ffff:ffff:ffff:ffff:ffff:ffff
CONF
  chown root:turnserver /etc/turnserver.conf
  chmod 640 /etc/turnserver.conf
fi
sed -i 's/^#\?TURNSERVER_ENABLED=.*/TURNSERVER_ENABLED=1/' /etc/default/coturn
install -d -m 750 -o root -g turnserver /etc/coturn-certs

echo "== Certificates"
# Copies the certificate to both servers; certbot also runs it after each renewal
install -d /etc/letsencrypt/renewal-hooks/deploy
cat > /etc/letsencrypt/renewal-hooks/deploy/chamchat <<HOOK
#!/bin/sh
set -eu
live=/etc/letsencrypt/live/$SMP_HOST
install -m 644 -o smp -g smp \$live/fullchain.pem /etc/opt/simplex/web.crt
install -m 600 -o smp -g smp \$live/privkey.pem /etc/opt/simplex/web.key
install -m 640 -o root -g turnserver \$live/fullchain.pem /etc/coturn-certs/cert.pem
install -m 640 -o root -g turnserver \$live/privkey.pem /etc/coturn-certs/key.pem
systemctl reset-failed smp-server 2>/dev/null || true
systemctl restart smp-server coturn
HOOK
chmod 755 /etc/letsencrypt/renewal-hooks/deploy/chamchat

# Waits for DNS to point here, gets the certificate, then turns itself off
cat > /usr/local/bin/chamchat-get-cert <<GET
#!/bin/sh
set -eu
if [ ! -d /etc/letsencrypt/live/$SMP_HOST ]; then
  mine=\$(hostname -I)
  for h in $SMP_HOST $TURN_HOST; do
    ip=\$(dig +short A \$h @1.1.1.1 | tail -1)
    case " \$mine " in *" \${ip:-none} "*) ;; *) echo "\$h does not point here yet"; exit 0 ;; esac
  done
  certbot certonly --standalone --non-interactive --agree-tos --register-unsafely-without-email \
    --cert-name $SMP_HOST -d $SMP_HOST -d $TURN_HOST --key-type rsa --rsa-key-size 4096
fi
/etc/letsencrypt/renewal-hooks/deploy/chamchat
systemctl disable --now chamchat-get-cert.timer
GET
chmod 755 /usr/local/bin/chamchat-get-cert
cat > /etc/systemd/system/chamchat-get-cert.service <<'UNIT'
[Unit]
Description=Get the ChamChat certificate once DNS is ready
[Service]
Type=oneshot
ExecStart=/usr/local/bin/chamchat-get-cert
UNIT
cat > /etc/systemd/system/chamchat-get-cert.timer <<'UNIT'
[Unit]
Description=Retry the ChamChat certificate
[Timer]
OnActiveSec=10s
OnUnitInactiveSec=15min
[Install]
WantedBy=timers.target
UNIT

if [ -n "$PAGES" ]; then
  echo "== ChamChat pages on $SMP_HOST"
  install -d /opt/chamchat /etc/systemd/system/smp-server.service.d
  rm -rf /opt/chamchat/pages
  cp -r "$PAGES" /opt/chamchat/pages
  chmod -R a+rX /opt/chamchat
  install -m 755 /opt/chamchat/pages/chamchat-pages /usr/local/bin/chamchat-pages
  install -m 644 /opt/chamchat/pages/chamchat-pages.conf /etc/systemd/system/smp-server.service.d/chamchat-pages.conf
fi

echo "== Firewall"
for p in 22/tcp 80/tcp 443/tcp 5223/tcp $XFTP_PORT/tcp 3478/tcp 3478/udp 5349/tcp 5349/udp 49152:65535/udp; do
  ufw allow "$p" >/dev/null
done
ufw --force enable

echo "== Start"
systemctl daemon-reload
systemctl enable smp-server xftp-server coturn fail2ban
systemctl restart xftp-server coturn fail2ban
# The message relay will not start without its certificate
if [ -f /etc/opt/simplex/web.crt ]; then
  systemctl restart smp-server
else
  systemctl enable --now chamchat-get-cert.timer
fi

turn_cred=$(sed -n 's/^user=//p' /etc/turnserver.conf)
umask 077
cat > $SUMMARY <<OUT
Message relay:  smp://$(cat /etc/opt/simplex/fingerprint)@$SMP_HOST
File server:    xftp://$(cat /etc/opt/simplex-xftp/fingerprint)@$XFTP_HOST:$XFTP_PORT
Call server:    stun:$TURN_HOST:3478
                turn:$turn_cred@$TURN_HOST:3478
                turns:$turn_cred@$TURN_HOST:5349
OUT
echo "== Done. Addresses are in $SUMMARY"

#!/usr/bin/env bash
# Starts a local Mosquitto broker for the integration tests with TCP, TLS,
# WebSocket, secure WebSocket, password protected and restricted listeners.
#
#   eval "$(tool/test_broker/start.sh)"
#   flutter test test/integration
#
# Requires `mosquitto`, `mosquitto_passwd` and `openssl` on the PATH.
set -euo pipefail

DIR="${MQTTEYE_BROKER_DIR:-$(mktemp -d)}"
mkdir -p "$DIR"
cd "$DIR"

openssl req -x509 -newkey rsa:2048 -nodes -days 7 -keyout ca.key -out ca.crt \
  -subj "/CN=MqttEye Test CA" >/dev/null 2>&1
openssl req -newkey rsa:2048 -nodes -keyout server.key -out server.csr \
  -subj "/CN=localhost" >/dev/null 2>&1
printf "subjectAltName=DNS:localhost,IP:127.0.0.1" > san.ext
openssl x509 -req -in server.csr -CA ca.crt -CAkey ca.key -CAcreateserial \
  -out server.crt -days 7 -extfile san.ext >/dev/null 2>&1

# Client certificate for mutual TLS (PEM and PKCS#12, password "secret").
openssl req -newkey rsa:2048 -nodes -keyout client.key -out client.csr \
  -subj "/CN=mqtteye-test-client" >/dev/null 2>&1
openssl x509 -req -in client.csr -CA ca.crt -CAkey ca.key -CAcreateserial \
  -out client.crt -days 7 >/dev/null 2>&1
openssl pkcs12 -export -in client.crt -inkey client.key -out client.p12 \
  -passout pass:secret >/dev/null 2>&1

: > passwd
mosquitto_passwd -b passwd alice wonderland >/dev/null 2>&1
chmod 0700 passwd
chmod 0644 server.key

cat > mosquitto.conf <<CONF
per_listener_settings true
listener 18830 127.0.0.1
allow_anonymous true
listener 18831 127.0.0.1
protocol websockets
allow_anonymous true
listener 18832 127.0.0.1
cafile $DIR/ca.crt
certfile $DIR/server.crt
keyfile $DIR/server.key
allow_anonymous true
listener 18833 127.0.0.1
protocol websockets
cafile $DIR/ca.crt
certfile $DIR/server.crt
keyfile $DIR/server.key
allow_anonymous true
listener 18834 127.0.0.1
allow_anonymous false
password_file $DIR/passwd
listener 18835 127.0.0.1
cafile $DIR/ca.crt
certfile $DIR/server.crt
keyfile $DIR/server.key
require_certificate true
allow_anonymous true
listener 18836 127.0.0.1
allow_anonymous true
acl_file $DIR/acl
CONF
# Anonymous clients may use it/ only: for refused publishes and subscriptions.
echo "topic readwrite it/#" > acl
chmod 0700 acl

# As root Mosquitto drops to the `mosquitto` user, which can't read the
# private temp dir; keep running as root instead.
if [ "$(id -u)" = 0 ]; then echo "user root" >> mosquitto.conf; fi

mosquitto -c mosquitto.conf -d
sleep 1
echo "export MQTTEYE_TEST_BROKER=127.0.0.1"
echo "export MQTTEYE_TEST_CA=$DIR/ca.crt"
echo "export MQTTEYE_TEST_CLIENT_DIR=$DIR"

#!/usr/bin/env sh
set -eu

mkdir -p /var/run/sshd /root/.ssh
chmod 700 /root/.ssh

if command -v ssh-keygen >/dev/null 2>&1; then
  ssh-keygen -A >/dev/null 2>&1 || true
fi

add_keys_file() {
  key_file="$1"
  if [ -f "$key_file" ]; then
    cat "$key_file" >> /root/.ssh/authorized_keys
  fi
}

if [ "${RUNAI_SSH_PUBLIC_KEY:-}" != "" ]; then
  printf '%s\n' "$RUNAI_SSH_PUBLIC_KEY" >> /root/.ssh/authorized_keys
fi

if [ "${SSH_AUTHORIZED_KEYS_FILE:-}" != "" ]; then
  add_keys_file "$SSH_AUTHORIZED_KEYS_FILE"
fi

# Common mounted locations used by platform wrappers.
add_keys_file /runai/.ssh/authorized_keys
add_keys_file /etc/runai/authorized_keys
add_keys_file /mnt/runai/.ssh/authorized_keys

if [ -f /root/.ssh/authorized_keys ]; then
  sort -u /root/.ssh/authorized_keys > /root/.ssh/authorized_keys.tmp || cp /root/.ssh/authorized_keys /root/.ssh/authorized_keys.tmp
  mv /root/.ssh/authorized_keys.tmp /root/.ssh/authorized_keys
  chmod 600 /root/.ssh/authorized_keys
fi

if [ -d /etc/ssh/sshd_config.d ]; then
  cat > /etc/ssh/sshd_config.d/99-runai.conf <<'CFG'
PermitRootLogin prohibit-password
PasswordAuthentication no
KbdInteractiveAuthentication no
PubkeyAuthentication yes
AllowTcpForwarding yes
X11Forwarding no
ClientAliveInterval 60
ClientAliveCountMax 3
CFG
else
  {
    echo "PermitRootLogin prohibit-password"
    echo "PasswordAuthentication no"
    echo "KbdInteractiveAuthentication no"
    echo "PubkeyAuthentication yes"
    echo "AllowTcpForwarding yes"
    echo "X11Forwarding no"
    echo "ClientAliveInterval 60"
    echo "ClientAliveCountMax 3"
  } >> /etc/ssh/sshd_config
fi

SSHD_BIN="$(command -v sshd || true)"
if [ "$SSHD_BIN" = "" ]; then
  for candidate in /usr/sbin/sshd /usr/bin/sshd /sbin/sshd; do
    if [ -x "$candidate" ]; then
      SSHD_BIN="$candidate"
      break
    fi
  done
fi
if [ "$SSHD_BIN" = "" ]; then
  echo "sshd not found in PATH"
  exit 1
fi

"$SSHD_BIN"

if [ "$#" -eq 0 ]; then
  exec sleep infinity
fi

exec "$@"

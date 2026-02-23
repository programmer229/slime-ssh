# SSH-enabled `slimerl/slime` image for Run:ai

This image extends `slimerl/slime:latest` with `sshd` so you can use SSH/port-forward based workflows.

## 1) Build and push

```bash
docker build -f Dockerfile.slime-ssh -t <registry>/<project>/slime-ssh:latest .
docker push <registry>/<project>/slime-ssh:latest
```

## 2) Run on Run:ai

Pass your public key into the container and keep it alive:

```bash
runai submit slime-ssh \
  --image <registry>/<project>/slime-ssh:latest \
  --command -- sleep infinity \
  --environment RUNAI_SSH_PUBLIC_KEY="$(cat ~/.ssh/id_rsa.pub)"
```

If your cluster already mounts `authorized_keys`, set:

```bash
--environment SSH_AUTHORIZED_KEYS_FILE=/path/to/mounted/authorized_keys
```

The entrypoint starts `sshd`, configures key-only auth, and then runs your command.

## 3) SSH in

Use your existing Run:ai SSH/forwarding flow (same one you use with `ghcr.io/jkminder/dlab-runai-images/pytorch:master`).

Container listens on port `22` internally.

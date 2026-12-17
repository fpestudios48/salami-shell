# SSH to the phone (host scripts)

`instalar.sh`, `probar.sh`, `desinstalar.sh` and `ajustes/instalar-ui.sh` verify the
phone host key by default: `StrictHostKeyChecking=yes` and
`UserKnownHostsFile=${SALAMI_SSH_KNOWN_HOSTS:-$HOME/.ssh/known_hosts}`. A changed
key or an unknown address fails before any command is sent.

## First connection / new IP

The phone is reached on port 2222:

    ssh-keyscan -p 2222 -H <phone-ip> >> ~/.ssh/known_hosts

Verify the printed fingerprint against the phone out of band (local console or a
previous session) before trusting it. `SALAMI_SSH_HOST`, `SALAMI_SSH_PORT`,
`SALAMI_SSH_KEY` and `SALAMI_SSH_KNOWN_HOSTS` override the target, port, key and
known_hosts file.

## Phone reinstalled or key changed

The owner can keep using the same address after a reinstall by removing the old
entry and scanning the new key:

    ssh-keygen -R '[<phone-ip>]:2222'
    ssh-keyscan -p 2222 -H <phone-ip> >> ~/.ssh/known_hosts

## Lab escape (explicit)

`SALAMI_SSH_STRICT=0 ./instalar.sh D --si` disables host-key verification and
uses `UserKnownHostsFile=/dev/null`. It exists only for lab/recovery work on a
throwaway device; it accepts any key and is not the default. Do not use it on an
untrusted network.

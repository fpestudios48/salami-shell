# Native Wi-Fi (ath12k)

The OnePlus 11 uses a Qualcomm WCN7850 (ath12k) over PCIe. The kernel and firmware in the
daily image already support it; this repository only adds the userspace side, because the
system has no NetworkManager.

## Tools

`salami-wifi` (in `scripts/`) provides:

    salami-wifi scan            # access points in range, one SSID per line
    salami-wifi connect <ssid>  # asks for the passphrase, stores a PSK, starts DHCP
    salami-wifi status          # ssid, signal and IP, or 'desconectado'
    salami-wifi autostart       # reconnect a saved network (run from sway at login)
    salami-wifi disconnect
    salami-wifi off

The passphrase is never stored: it is converted to the WPA2 PSK with PBKDF2-HMAC-SHA1
(`hashlib.pbkdf2_hmac`), and only the PSK is written to `/root/.config/wpa_supplicant.conf`
with mode 600. DHCP uses busybox `udhcpc`.

## Use

Settings -> Connections -> WiFi opens the network list; after the passphrase the shell calls
`udhcpc`. A saved network reconnects on boot through `salami-wifi autostart`.

## Tested

Association, WPA2 handshake, ICMP to the access point and internet through NAT were verified
on 2026-12-03 against a temporary host hotspot. The regulatory domain comes from the firmware
(`country 00`), so 5 GHz channels are scanned passively; use a 2.4 GHz network if association
is slow.

# Native Wi-Fi (ath12k)

The OnePlus 11 uses a Qualcomm WCN7850 (ath12k) over PCIe. The kernel and firmware in the
daily image already support it; this repository only adds the userspace side, because the
system has no NetworkManager.

## Tools

`salami-wifi` (in `scripts/`) provides:

    salami-wifi scan            # access points in range, one SSID per line
    salami-wifi redes           # <signal><TAB><ssid><TAB><security><TAB><band>, strongest first
    salami-wifi connect <ssid>  # asks for the passphrase, stores a PSK, starts DHCP
    salami-wifi connect-open <ssid>   # open network, no passphrase
    salami-wifi status          # ssid=/signal=/ip= lines, or 'desconectado'
    salami-wifi autostart       # reconnect a saved network (called from salami-session)
    salami-wifi disconnect
    salami-wifi off

The passphrase is never stored: it is converted to the WPA2 PSK with PBKDF2-HMAC-SHA1
(`hashlib.pbkdf2_hmac`), and only the PSK is written to `/home/salami/.config/wpa_supplicant.conf`
(mode 600). Reconnecting to the same SSID **replaces** its `network={}` block, so a mistyped
passphrase can be corrected without editing the file. DHCP uses busybox `udhcpc`.

## Settings page

Settings -> Connections -> WiFi opens `ajustes/WiFi.qml`, a resident page inside the shell:
network list sorted by signal (security, band and dBm per row), on-screen password field with
the wvkbd keyboard, and the connection result in the same page. It does not use `wofi` or
`foot`.

Data flow through run files, so the UI thread never waits for a scan:

    salami-wifi-redes                           -> /run/salami/redes
    salami-wifi connect|connect-open <ssid>     -> /run/salami/red-res

`WiFi.qml` starts the scan asynchronously, polls `/run/salami/redes` every 500 ms, and after a
tap either connects directly (open network) or opens the password panel. The result is
classified as connected (SSID + IP), associated without IP (usually a wrong passphrase),
wrong passphrase (when wpa_supplicant reports it) or generic failure.

## Why not wofi (2026-12-05)

The previous selector was `salami-red`, a `wofi --dmenu` list plus a second `wofi --password`
dialog. On this device it failed in three ways, measured with `swaymsg -t get_tree` and
screenshots:

- wofi 1.5.3 does not accept percentages for `--width`/`--height`: `92%` was parsed as 92 px,
  so the window was 92x70 px instead of about 397x674.
- Its entries were never painted (the surface stayed empty), so no network could be picked.
- Each attempt could leave an extra window behind; the single-instance guard had a logic bug.

The native page replaces it for the UI. `salami-red` is kept as a terminal fallback for SSH
work, with two fixes: pixel sizes computed from the Sway output size and an `flock` single
instance. wofi entry rendering is still unreliable on this setup, so the UI does not use it.

## Tested

- 2026-12-03: association, WPA2 handshake, ICMP and internet through NAT against a temporary
  host hotspot.
- 2026-12-05: native page: list with 17-21 networks, tap a network, type a passphrase on the
  wvkbd keyboard, connect attempt and error message in the page. A successful login with a
  real credential is still pending because no network keys are stored on the device.
- The touch UI was driven over SSH with a small wlr-virtual-pointer client to check the flow
  end to end; the page itself only uses regular Qt mouse/touch events.

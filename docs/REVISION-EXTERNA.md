# External model review (MiniMax M4): is it worth it?

Short answer: **not for the main loop, yes as a one-off second opinion** if you want an independent
architecture/style review. The bottleneck of this project is on-device iteration (flashing, testing
touches, hardware quirks), not reasoning, and this session already holds the device context.

## What M4 offers (2026-12-07)

- 2.74 T total parameters, 66 B active per token, 1 M token context, natively multimodal; weights
  announced as open-source (to be released); API: $0.80/M input, $3.10/M output, $0.05/M cached input.
- Source: https://www.minimax.io/blog/m4 (pricing paragraph in the same page).

## Cost of a useful review

A curated brief is ~40-80 k tokens (brief, audit doc, slider doc, relevant QML/scripts), i.e. about
$0.03-0.07 input plus a few thousand output tokens (cents). Cheap, but only useful if the question is
well scoped.

## What to send (and what not)

Send: `docs/AUDITORIA-UI.md`, `docs/SLIDER.md`, `docs/NOTIFICACIONES.md`, `brief-moviles.md` (device
state), the QML files under `ajustes/`, and the scripts being reviewed. Do not send: keyboxes,
serials/IMEI, MAC addresses, private SSIDs or full logs with personal data.

## Prompt template

```text
You are reviewing the QML shell of a OnePlus 11 running a mainline Linux + Sway session
(Alpine, Qt 6.11, 432x964 logical screen, wvkbd keyboard, custom QML daemon 'salami-ui').

Context files are attached. The device is not available to you; base every claim on the files.

Task:
1. Review the QML pages for layout/contrast/theme-consistency bugs and for patterns that break
   when the accent colour or language changes. Cite file and line.
2. Review the notification pipeline (salami-avisar -> /run/salami-notifs -> Eventos.qml) and the
   alert-slider daemon/calibration flow for races, stale state or failure modes.
3. Propose concrete fixes as unified diffs or exact replacements, ordered by risk.

Constraints: do not invent device behaviour you cannot see; mark uncertainty. Keep the visual
language (dark glass, accent borders, rounded 14-16 px, 22 px content margins). Reply in Spanish.
```

## Recommendation

Use the local agent for implementation and testing; only call M4 (or another frontier model) when
you want a fresh perspective on a specific design decision. The 1 M context is not an advantage we
need: our context is small when curated, and the expensive part is physical testing.

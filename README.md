<div align="center">

# Assistive Smart Mirror

**A low-cost smart mirror that helps people with memory difficulties get through the day: medicine reminders, a daily checklist, spoken alerts and a HELP button, all controlled without touching anything.**

![C++](https://img.shields.io/badge/C++-00599C?logo=cplusplus&logoColor=white)
![JavaScript](https://img.shields.io/badge/JavaScript-F7DF1E?logo=javascript&logoColor=black)
![Node.js](https://img.shields.io/badge/Node.js-339933?logo=nodedotjs&logoColor=white)
![Arduino](https://img.shields.io/badge/Arduino%20Mega-00878F?logo=arduino&logoColor=white)
![Raspberry Pi](https://img.shields.io/badge/Raspberry%20Pi%204-A22846?logo=raspberrypi&logoColor=white)

<img src="docs/screenshots/dashboard.png" width="820" alt="Main dashboard: clock, appointments, today's medicines and the daily checklist">

*Main dashboard, captured on the running Raspberry Pi*

</div>

## Highlights

- **Wakes up when you walk past** (PIR motion sensor) and greets the user by name.
- **Contactless hand gestures** with an ultrasonic sensor: a short wave ticks the next task or confirms a medicine, a long hold starts a timer or cancels HELP.
- **Medicine reminders** that are full-screen, spoken aloud, and repeated until confirmed, with an amber LED and a beep.
- **HELP button:** red full-screen alert, buzzer and spoken message for a carer.
- **Reliable by design:** custom USB serial protocol between the Arduino and the Pi, with automatic reconnection if the cable is unplugged.

## How it works

Raspberry Pi 4 runs **MagicMirror²** (open source, MIT) plus one custom module, **MMM-AssistCare** (JavaScript, Node.js).
An Arduino Mega 2560 runs C++ firmware for the sensors and physical alerts, and talks to the Pi over USB serial.

> **Scope of this build.** The prototype runs on a standard HDMI monitor. The two-way mirror
> panel and frame are specified but not built (outside the project budget), so they are future work.
> The mirror is a passive layer in front of the same display: no software changes when it is added.

```
PIR ─┐                        USB serial                 ┌─ HDMI monitor (two-way mirror: future work)
HC-SR04 ─┤  Arduino Mega ◄──────────────────►  Raspberry Pi 4 ─┤
HELP button ─┤ (smartmirror_node.ino)  EVT:MOTION/HAND/HELP ►  MagicMirror² ├─ USB speaker (espeak-ng / Piper)
LEDs + buzzer ◄┘                      ◄ LED/BUZZ           + MMM-AssistCare
```

Prototyped in Tinkercad and [Wokwi](docs/wokwi-diagram.json) before building the hardware.

## Screens

| HELP requested | Diagnostics (admin) panel |
| --- | --- |
| <img src="docs/screenshots/help-requested.png" alt="Full-screen red HELP REQUESTED alert"> | <img src="docs/screenshots/diagnostics.png" alt="Diagnostics panel with serial link, sensor readings, test outputs and live serial log"> |
| Pressing the HELP button turns the whole screen red, speaks a message, blinks the red LED and pulses the buzzer. It shows when HELP was pressed and how the carer cancels it. | Hidden maintenance panel: triple-click the clock or press **A**. Shows the serial link, live sensor readings and event counts, buttons to test every LED, the buzzer, the speaker and a reminder, and the raw serial log. Closes itself after 60 s or with **Esc**. |

All three screenshots were taken from the running Raspberry Pi 4 with `grim` (1920 × 1080).

## What is where

| Path | What it is |
| --- | --- |
| `arduino/smartmirror_node/smartmirror_node.ino` | **The firmware on the board.** PIR, HC-SR04 hand detection, debounced HELP, LEDs, buzzer |
| `arduino/smartmirror_demo/smartmirror_demo.ino` | Standalone bench demo with human-readable serial output; needs no Pi |
| `arduino/pin_check/pin_check.ino` | Minimal wiring check for the first build |
| `docs/OPERATING.md` | **Everything the mirror can do and how to do it** — controls, timer, medicines, diagnostics |
| `docs/PROTOCOL.md` | Serial message format, LED meanings, **pin map and wiring**, as built |
| `docs/SMART_MIRROR_SETUP.md` | Breadboard layout, Pi setup steps, troubleshooting table |
| `docs/bench-wiring.html` | Interactive pin map for the first bench build |
| `docs/wokwi-diagram.json` | Wokwi simulation of the step-1 circuit |
| `MagicMirror/modules/MMM-AssistCare/` | Custom module (copied into `~/MagicMirror/modules/`) |
| `…/node_helper.js` | Backend: serial link + auto-reconnect, reminder scheduler, checklist state, TTS queue, screen sleep |
| `…/MMM-AssistCare.js` / `.css` | Dashboard and full-screen reminder / HELP overlays |
| `…/data/schedule.json` | **Medicines, exercises, checklist — edit this file** (reloads automatically within 5 s) |
| `…/data/appointments.ics` | Sample appointments read by the built-in calendar module |
| `…/data/state.json` | Created at runtime: today's ticks / "taken at" times. Resets at midnight. |
| `MagicMirror/config/config.js` | MagicMirror² config (clock, calendar, alert, MMM-AssistCare) |
| `MagicMirror/css/custom.css` | High-contrast overrides for the built-in modules |
| `scripts/setup-pi.sh` | One-shot Pi install |

## Feature coverage (the 12 selected features)

| # | Feature | How |
| --- | --- | --- |
| 1 | Automatic wake-up | `MOTION` → screen on (`wlr-randr`), greeting. Screen off after `screenTimeoutSec` of no motion — never while a reminder, HELP or timer is active. |
| 2 | Contactless hand control | `HAND` (≥ 0.3 s, then removed) and `HANDHOLD` (≥ 1.5 s). 1 s cooldown + must remove hand before the next gesture. |
| 4 | Medication reminders | `schedule.json` → full-screen prompt + speech + amber LED + beep. Repeats every 5 min, up to 3 times, then shown as "Not taken". Hand = "taken at 08:03". |
| 5 | Daily checklist | `HAND` ticks the next task (spoken: "Brush teeth, done. Next: …"). Saved across reboots, resets daily. Also clickable with a mouse. |
| 6 | HELP button | Red full-screen alert, spoken message, red LED blinking, buzzer pulsing for 30 s. Carer cancels with a hand hold near the mirror, by pressing HELP again after 10 s, or with the `C` key. Local only. |
| 7 | Audio reader | espeak-ng (works out of the box) or Piper (natural voice, offline). Queue so messages never overlap. |
| 8 | High contrast | Large bold white-on-black, status shown with words and symbols, not colour alone. |
| 10 | Visual alerts | LEDs: green = all fine, amber blink = waiting for confirmation, red blink = HELP. Full-screen overlays. |
| 11 | Appointments | Built-in `calendar` module (ICS file or Google Calendar iCal link) → spoken 60 and 15 min before. |
| 12 | Personalised welcome | `userName` greeting by time of day, plus spoken time, tasks left and next medicine. Max once per 30 min. |
| 14 | Touch-free timer | When no reminder is showing, `HANDHOLD` starts a 5-min timer / cancels it. Large countdown, spoken + full-screen when done. |
| 18 | Exercise prompts | `schedule.json` exercises with steps, read aloud, acknowledged by hand. Not medical monitoring. |
| – | Diagnostics panel | Hidden admin view (triple-click the clock or press `A`): serial status, sensor readings, event counts, LED / buzzer / speaker / reminder / HELP test buttons, live serial log. |

**What a hand gesture does** (in priority order): HELP active → long hold cancels it · a reminder is showing → confirms it · otherwise short = tick next task, long = start/stop timer.

## Setup

1. Flash **Raspberry Pi OS (64-bit, Desktop)** with Raspberry Pi Imager. Set user, Wi-Fi, time zone.
2. Put this folder on the Pi (`git clone` your repo), then:
   ```bash
   bash scripts/setup-pi.sh
   ```
   Add `--piper` for the nicer voice. Log out and in once afterwards (serial permission).
3. Upload `arduino/smartmirror_node/smartmirror_node.ino` with the Arduino IDE
   (Board: Arduino Mega or Mega 2560, Processor: ATmega2560), then plug the board into the Pi.
4. `pm2 logs mm` should show `serial open on /dev/ttyACM0`.

## Bench testing order

1. **Arduino alone** — Arduino IDE Serial Monitor at 115200, line ending "Newline". You should see `READY`, the LED/beep self-test, then `MOTION`/`NOMOTION`, `HAND`, `HANDHOLD`, `HELP`. Type `LED:A:BLINK`, `BUZZ:BEEP`, `DEBUG:ON` (shows `DIST:` to tune `HAND_CM`).
2. **Pi alone** — no Arduino needed. In the mirror window press **M** motion · **H** hand · **J** hand-hold · **E** HELP · **C** cancel HELP · **R** test reminder. To test a real reminder now, set a medicine's `time` to two minutes from now in `schedule.json`.
3. **Together** — unplug the Arduino while running: the dashboard shows "Sensors disconnected", reminders keep speaking, and it reconnects by itself when plugged back in.

2. **Pi alone** — no Arduino needed. In the mirror window press **M** motion · **H** hand · **J** hand-hold · **E** HELP · **C** cancel HELP · **R** test reminder · **A** diagnostics panel. To test a real reminder now, set a medicine's `time` to two minutes from now in `schedule.json`.
3. **Together** — unplug the Mega while running: the dashboard shows "Sensors disconnected", reminders keep speaking, and it reconnects by itself when plugged back in.

## Demo script

approach (PIR) → screen wakes, "Good morning, Sara…" → reminder fires (set a time 1 min ahead) → spoken + amber LED → hand near sensor → "marked as taken at …", green LED → short hand = tick a task → long hand = timer → press HELP → red screen + buzzer → carer holds hand 2 s → cancelled.

## Hardware tuning notes

- `HAND_CM` (12 cm) and the PIR pots depend on where the sensors sit in the frame — tune with `DEBUG:ON`.
- Screen on/off uses `wlr-randr`; `setup-pi.sh` detects the output name. If your monitor doesn't wake from a DPMS off, set `screen.offCommand` to `""` and the screen will just stay on.
- `npm run start:wayland` is the MagicMirror² Wayland start script; if your MagicMirror² version names it differently, check `~/MagicMirror/package.json` and run `pm2 delete mm` + start again.
- The Piper download URLs in `setup-pi.sh` point to the 2023.11.14-2 release and the alba voice; check they still resolve.
- Remote HELP notification is intentionally not included (local alert is the agreed baseline).

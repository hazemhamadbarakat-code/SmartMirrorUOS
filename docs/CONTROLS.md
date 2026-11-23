# Functions and how to trigger them

Every feature of the mirror can be driven two ways: from the Arduino hardware,
or from the keyboard. The keyboard path exists so the system can be demonstrated
and tested without a person standing in front of the sensors, and it produces the
same internal events as the hardware, so nothing is faked downstream.

Keyboard simulation is controlled by `keyboardSimulation` in `config.js`. It is
currently `true`. Turn it off for an unattended demo if a keyboard is attached,
otherwise a stray keypress can fire an alert.

## Function reference

| Function | What it does | From the Arduino | From the keyboard |
|---|---|---|---|
| Presence / wake | Wakes the screen, speaks the welcome (rate-limited by `welcomeCooldownMinutes`), and repeats a waiting reminder if it was last spoken over 60 s ago | PIR on **D2** → `EVT:MOTION:1` | **M** |
| Presence ends | Starts the screen-idle countdown from the moment the person left | PIR timeout in firmware (`MOTION_HOLD_MS`, 5000 ms) → `EVT:MOTION:0` | no key (sent only by the board) |
| Hand wave | Acknowledges the reminder on screen, or ticks the next checklist task when no reminder is up | HC-SR04 on **D3/D4**, hand closer than 20 cm → `EVT:HAND:1` | **H** |
| Hand hold | Cancels a HELP alert, or starts/stops the timer when no alert is up | Hand held closer than 8 cm for 1 s → `EVT:GESTURE:SELECT` | **J** |
| HELP alert | Red screen, spoken message, red LED blinking, buzzer pulsing for `helpBuzzSeconds` | HELP button on **D5** → `EVT:HELP` | **E** |
| Cancel HELP | Stops the alert and the buzzer | Hand hold, as above | **C** |
| Test reminder | Pushes a medication reminder so the alert path can be shown on demand | admin panel button | **R** |
| Diagnostics panel | Live sensor readings, link state, counters, and manual output tests | triple-click the clock | **A**, closed with **Escape** |
| Force cancel | Clears a HELP alert whatever the cancellation settings say, and dismisses a waiting reminder | no hardware equivalent | **F** three times inside 1.5 s |

## The on-screen Functions card

The card to the left of the medicines lists only the main functions, one line
each, under a yellow "Demo purposes" label. It is a demonstration aid, not part
of the product: set `showFunctionList: false` in `config.js` to remove it. The
full set of controls is the table above.

## Dismissing a reminder

A reminder on screen is acknowledged, not dismissed: the system records that the
dose was taken. From the Arduino that is a hand wave in front of the ultrasonic
sensor; from the keyboard it is **H**. Either one acknowledges whichever alert is
at the front of the queue.

**F** three times is different. It is an override for demonstrations: it clears a
HELP alert regardless of `helpCancelByHandHold`, `helpCancelBySecondPress` and
`helpCancelAfterSec`, and acknowledges a waiting reminder as well, returning the
mirror to its resting state in one shortcut. It has no hardware equivalent by
design, since a real user must not be able to clear an alert that easily.

Note that **C** already cancels a HELP alert from the keyboard with no waiting
period. The `helpCancelAfterSec` delay applies only to a second press of the
physical HELP button.

## Timings

Every figure below is read from the running configuration, not from the report.

### HELP alert

| What | Value | Where |
|---|---|---|
| Buzzer pulses for | 30 s | `helpBuzzSeconds` |
| Second button press cancels, but not before | 10 s | `helpCancelAfterSec` |
| Hand hold cancels | immediately, no wait | `helpCancelByHandHold` |
| Keyboard C cancels | immediately, no wait | — |
| Triple-F force cancel, presses within | 1.5 s | `forceCancelWindowMs` |
| Button ignores repeat presses for | 2000 ms | firmware `HELP_LOCK_MS` |
| Button debounce | 30 ms | firmware `DEBOUNCE_MS` |

The 10 s figure is the one worth explaining: a second press of the physical HELP
button is the only cancel path on a mirror with no keyboard and no working hand
sensor, but it must not let a confused user clear their own alert by pressing
twice in a row. Ten seconds is long enough to break a double-tap and short enough
that a carer is not stuck waiting.

### Presence and screen

| What | Value | Where |
|---|---|---|
| Presence drops after the PIR goes quiet for | 5000 ms | firmware `MOTION_HOLD_MS` |
| Screen sleeps after no motion for | 300 s | `screenTimeoutSec` |
| Spoken welcome repeats no sooner than | 5 s | `welcomeCooldownSeconds` |
| Greeting stays on screen for | 10 s | `welcomeDisplaySeconds` |
| A second movement hides it again, within | 5 s | `welcomeToggleWindowMs` |

### Hand sensor

| What | Value | Where |
|---|---|---|
| Hand detected closer than | 20 cm | firmware `HAND_CM` |
| Hand released beyond | 25 cm | firmware `HAND_RELEASE_CM` (hysteresis) |
| Hand hold needs closer than | 8 cm | firmware `SELECT_CM` |
| Held for | 1000 ms | firmware `SELECT_HOLD_MS` |
| One wave counts once per | 2000 ms | `handCooldownMs` |
| Echo timeout, reported as -1 | 25000 us | firmware `pulseIn` timeout |

### Reminders

| What | Value | Where |
|---|---|---|
| Unacknowledged reminder repeats every | 5 min | `repeatMinutes` |
| Then marked missed after | 3 repeats | `maxRepeats` |
| After a reboot, still reminds if the dose was within | 60 min | `catchUpMinutes` |
| Appointment warnings | 60 and 15 min ahead | `appointmentLeadMinutes` |
| Timer length | 5 min | `timerMinutes` |

### Buzzer

| What | Value | Where |
|---|---|---|
| Reminder chirp | 800 ms | `buzzBeepMs` |
| HELP pulse, on | 1200 ms | `buzzOnMs` |
| HELP pulse, period | 1800 ms | `buzzPeriodMs`, so 1200 on and 600 off |
| Firmware limit per command | 1 to 5000 ms | `BUZZ:<1-5000>` |

### Link and diagnostics

| What | Value | Where |
|---|---|---|
| Board heartbeat | every 10000 ms | firmware `HEARTBEAT_MS` |
| Distance polled while the panel is open | every 250 ms | `node_helper.js` |
| Diagnostics panel closes itself after | 60 s | `adminTimeoutSec` |
| Clock clicks to open it, within | 3 clicks / 1200 ms | `adminClicks`, `adminClickWindowMs` |

Firmware values are read from `arduino/smartmirror_node/smartmirror_node.ino`. The
board currently answers `RDY:UNO:1`, which that sketch does not print, so confirm
these against the firmware actually on the board before quoting them.

## Outputs the Pi drives

| Output | Pin | Command on the wire |
|---|---|---|
| Green LED | D8 | `LED:GREEN:ON` / `OFF` / `BLINK` |
| Amber LED | D9 | `LED:AMBER:...` |
| Red LED | D10 | `LED:RED:...` |
| Buzzer | D11 | `BUZZ:<1-5000>` — milliseconds, one beep, stops by itself |
| Distance request | — | `DIST?`, answered with `DIST:<cm>` |
| Link check | — | `PING`, answered with `RDY:UNO:1` |

The firmware understands no other buzzer command. There is no `OFF` and no pulse
mode, so a sustained alert is produced on the Pi by re-arming `BUZZ:<ms>` on an
interval. See `startBuzzPulse()` in `node_helper.js`.

## Buzzer timings

These live in the module defaults in `MMM-AssistCare.js` and can be overridden in
`config.js`.

| Setting | Value | Meaning |
|---|---|---|
| `buzzBeepMs` | 800 | Single chirp when a reminder is announced |
| `buzzOnMs` | 1200 | On-time of each pulse during a HELP alert |
| `buzzPeriodMs` | 1800 | Gap between pulse starts, giving 1200 ms on and 600 ms off |
| `helpBuzzSeconds` | 30 | How long the HELP alert keeps pulsing unless cancelled |

## Welcome cooldown

`welcomeCooldownSeconds` takes precedence over `welcomeCooldownMinutes` when it is
set, so the demo value does not have to be written as a fraction of a minute.

| Setting | Value | Meaning |
|---|---|---|
| `welcomeCooldownSeconds` | 5 | The spoken welcome re-triggers this soon after the last one |
| `welcomeCooldownMinutes` | 30 | Used only when the seconds setting is removed or set to null |
| `welcomeDisplaySeconds` | 10 | How long the greeting stays on screen before it clears itself |
| `welcomeToggleWindowMs` | 5000 | A second movement inside this window takes the greeting down again |
| `welcomeOnHand` | true | A hand in front re-shows the greeting, without speaking it again |

A hand in front of the sensor re-shows the greeting silently, so it can be flashed
on demand. The spoken welcome still follows the cooldown, so repeated hand waves
do not make the mirror talk over itself.

Five seconds is a demonstration setting. In normal use it means the mirror greets
the person again every five seconds while they stand in front of it, which would
be intrusive for the intended user. Remove `welcomeCooldownSeconds` from
`MMM-AssistCare.js` to fall back to the 30-minute behaviour described in the report.

Cancelling stops the next pulse but cannot abort one already sounding, so silence
follows within `buzzOnMs`. This is a consequence of the firmware having no OFF
command, not a defect in the Pi-side logic.

# Catat Sehat — Design System (Oura-Inspired Warm Paper Wellness)

Adapted from `awesome-design-md` (`oura/DESIGN.md`) for **Catat Sehat** (offline-first Flutter personal & family health journal).

## Design Read
> Mobile personal & family health journal for everyday Indonesian users (including parents and seniors), in a warm-paper editorial wellness style, dial **ENERGY 1 / RHYTHM 2 / MOTION 2**.

## 1. Visual Theme & Atmosphere
- **Warm-paper canvas** (`#F7F1E8`) instead of cold hospital white/blue, reducing clinical anxiety during daily blood pressure, glucose, and lab check-ins.
- **Crisp elevated surfaces** (`#FFFFFF`) separated by warm 1px hairline borders (`#E1DCD3`) rather than heavy drop shadows.
- **Color discipline:** Warm neutral **Stone** (`#4A4741`) and **Ink** (`#1C1B1A`) carry navigation, labels, icons, and secondary controls. **Action Blue** (`#2A72DE`) is reserved strictly for decisive primary CTAs (maximum 1 blue moment per screen).
- **Dark Mode (Ink World):** Near-black warm canvas (`#101012`) with soft ink cards (`#19191C`), warm cream text (`#F7F1E8`), and warm hairline dividers (`#2E2D32`).

## 2. Color Palette & Roles

| Token | Light | Dark (Ink World) | High Contrast Light | Role |
| :--- | :--- | :--- | :--- | :--- |
| `canvas` (`bgBottom`) | `#F7F1E8` | `#101012` | `#FAF7F2` | Default warm-paper page background |
| `surface` (`cardBg`) | `#FFFFFF` | `#19191C` | `#FFFFFF` | Elevated cards, sheets, inputs |
| `surfaceAlt` | `#EFE8DC` | `#232327` | `#EAE2D4` | Chips, secondary containers, skeleton base |
| `hairline` (`border`) | `#E1DCD3` | `#2E2D32` | `#5E5A53` | 1px warm structural dividers |
| `ink` (`textPrimary`) | `#1C1B1A` | `#F7F1E8` | `#0E0D0C` | Primary headings, metric values, body text |
| `stone` (`textSecondary`) | `#4A4741` | `#C9C3B8` | `#2B2925` | Secondary labels, icons, active nav state |
| `ash` (`textMuted`) | `#7A7772` | `#918C84` | `#4E4B45` | Timestamps, units, captions (WCAG AA checked) |
| `primary` (Action Blue) | `#2A72DE` | `#6AA3FF` | `#164EA6` | Primary CTA pill buttons only |
| `normalGreen` (Forest) | `#1F6E43` | `#52C783` | `#125430` | Optimal / Normal clinical status |
| `lowYellow` (Gold) | `#9E7108` | `#F0C44D` | `#7A5300` | Low / Borderline caution |
| `riskOrange` (Ochre) | `#B86B11` | `#F0A24B` | `#914C00` | Elevated / Risk clinical status |
| `highRed` (Clay-Crimson) | `#C9362B` | `#F26B63` | `#A11E14` | High / Critical clinical status |

## 3. Typography Rules
- **Offline Zero-Bloat Pairing:** System editorial `serif` for calm screen headers and display greetings, paired with clean system `sans-serif` for all readable UI copy and clinical labels.
- **Tabular Numbers:** All numeric health readings (BP, glucose, BMI, lab values, timestamps) use `FontFeature.tabularFigures()` for effortless vertical scanning.
- **Large Text Ready:** All layouts scale cleanly with `AppSettingsController.largeTextEnabled` (up to `1.42x`).

## 4. Shapes & Elevation
- **Cards:** `20px` radius, `1px` hairline border, zero or ultra-soft warm shadow (`#1C1B1A` at 4% opacity).
- **Inputs:** `12px` radius, white fill on cream or warm alt fill, `1.5px` focus border.
- **Primary CTAs & Pills:** `999px` full pill radius, minimum `48px` height.
- **Bottom Sheets:** `24px` top radius, warm scrim, centered `40x4px` drag handle.

## 5. Interaction & Motion (`open-ui` References)
- **Tab & Segmented Controls (`1912069618` Dropset):** Smooth sliding pill indicator with spring-like deceleration (`Curves.easeOutCubic`, `220ms`), instant when `MediaQuery.disableAnimations` is true.
- **Data Entry Bottom Sheet (`1122654838` Harvee):** Keyboard-safe modal sheet with warm scrim and smooth status pill color morph on save.
- **Trend Chart Scrubbing (`1057392718` Gentler Streak):** Drag/tap scrubbing with vertical dashed guide, subtle haptic tick, animated readout header, and prev/next steppers for accessibility.
- **Loading & Empty States (`1961521810` Bevel, `1655845202` Riveo):** Structured warm skeleton placeholders on load; typography-led empty states guiding directly to the primary record button.

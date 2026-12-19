# Real recordings to make

The site shows the app through pictures the app drew itself (since 2026-12-19 no HTML recreations: see PICTURES.md). Five short screen recordings from a real Mac would show it moving next to them. Each has a place on the page that stays empty until its file exists:

| id | What to record | Length | Size of the file | Where it appears |
|---|---|---|---|---|
| `panel-drop` | A full-screen app (an editor) in front. Press F1: the panel comes down from the notch with two tabs, type `ls`, press F1 again and it goes up. | 6–8 s, loops | 1600 × 1000 | Hero, under the video |
| `split-drag` | Panel open with three tabs. Drag one tab to the right edge (the drop hint shows), then another to the bottom of the new pane, then drag a divider. | 8–10 s | 1600 × 1000 | Tabs and splits |
| `notch-states` | Only the top of the screen around the notch. A neutral agent session: the ring turns, the island turns orange and the question card hangs down, answer it, the done mark. | 10–12 s | 1600 × 500 | The notch island |
| `bat-life` | Close-up under the notch with the panel hidden: the bat dozing, echoes while something runs, its eyes following the pointer, then playing with it when the pointer lingers. | 8 s | 1600 × 500 | Mascots |
| `settings-tour` | The settings window (since 2026-12-19 a window of its own with a sidebar, no longer over the panel): in Appearance click two themes in the gallery; in Panel drag the opacity slider (the lens) and change the position; in Shortcuts record a new key on the key cap. | 12 s | 1600 × 1000 | Settings |

How to make one:

1. Record the area with ⇧⌘5 → "Record Selected Portion" (or QuickTime). Use Retina size, at least twice the file size above.
2. Before recording: a demo folder and neutral text only, no real project names, accounts, tokens or messages; hide personal menu bar items; the default theme (Wombat) unless the clip is about themes.
3. Convert and put it in place (from `site/`):

   ```sh
   ffmpeg -i ~/Desktop/split-drag.mov -vf "scale=1600:-2,fps=30" -c:v libx264 -pix_fmt yuv420p -crf 26 -preset slow -an -movflags +faststart public/rec/split-drag.mp4
   ffmpeg -ss 2 -i public/rec/split-drag.mp4 -frames:v 1 -q:v 3 public/rec/split-drag.jpg
   ```

   Aim for under 2.5 MB per clip. No sound.
4. `npm run build`. The clip appears with its caption (`rec.<id>` in the message files), plays only while on screen, and under reduced motion waits with its controls.

Optional: replace `public/img/og.png` (the picture shown when the link is shared, 1200 × 630, now a picture of the HTML hero) with a real screenshot of the panel under the notch.

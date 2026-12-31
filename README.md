# POIRIX

*Nothing drawn is ever quite finished.*

You wake on a beach with an ancient journal on your chest. It belonged to Poirix, who drew this whole coast and never finished any of it. Now the sea is rubbing it out. Whatever you draw on his pages becomes real, so draw your way across, and finish what he couldn't.

A story-driven game for Android, made with Godot 4.9 dev 1. It plays offline, in landscape, and lasts about an hour.

## The story

| | Chapter | What you draw for | Who you finish |
|---|---|---|---|
| I | The Broken Crossing | A way over the water, a way up the light | The Tide Keeper, who was never given eyes |
| II | Saltmarket | A living: orders for four traders, and Oriel Vance, who buys drawings | |
| III | The Long Gale | Anything that has ever left the ground | The Heron, who has one wing |
| IV | The Drowned Library | Light, and a key | The Archivist, who has no mouth |
| V | The Last Page | The coast itself | You will see |

## How it plays

- **Draw in the journal.** The book reads your sketch on the phone itself, with a small neural network trained on Google's Quick, Draw! drawings. It knows 65 things. If it guesses wrong, tap one of its other guesses, or choose from the list.
- **What you draw is what you get.** Your own lines are printed on the thing that appears.
- **Travel is up to you.** Bridge, tightrope, ladder, stairs, boat, raft, balloon, wings, umbrella, mushroom, door. Between chapters you draw your route on the chart and your little boat sails it.
- **Sell what you draw.** The clearer the drawing, and the more of yourself in it, the better Vance pays.
- **You never carry a weapon.** Each boss is an unfinished drawing. Last out its storm behind something solid, then kneel with the journal and draw the part that is missing.

Drag the left side to walk and the right side to look. The quill opens the journal. **Settings** has *Gentle* danger, where nothing can hurt you, and three picture qualities.

## Build and test

Use the official Godot 4.9 dev 1 editor with its matching export templates.

```sh
godot --headless --import
godot --headless --fixed-fps 60 -- --test            # plays the whole story and prints POIRIX PASS
godot -- --shots --chapter=3                          # takes a picture of a chapter
mkdir -p build && godot --headless --export-debug Android build/Poirix.apk
```

Android export needs an Android SDK and a JDK. The debug key is made fresh on each build machine, so uninstall an older debug build first. That also removes its save.

## How it was made

Everything here can be rebuilt from `tools/`.

| Folder | What it does |
|---|---|
| `tools/script.py` | The script: every line, who says it and how |
| `tools/voices.py`, `voices_finish.py`, `voices_check.py` | Casts and records the voices with VoxCPM2, treats them, then listens back for mistakes |
| `tools/art/people.py`, `cast.py`, `talk.py` | Photographs the cast, cuts them out in relief, and teaches their faces to speak |
| `tools/art/fetch.py`, `prep.py` | Brings in the photoscanned places and makes them light enough for a phone |
| `tools/art/journal.py`, `chart.py`, `sketch.py`, `icon.py` | The book, the sea chart, the engravings and the icon |
| `tools/audio/` | The score and the sounds |
| `tools/train_hand.py` | Trains the part of the book that reads drawings |

None of the people in the game exists. Their faces and voices are synthetic. See [CREDITS.md](CREDITS.md) for every source and licence.

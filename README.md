# POIRIX · The Broken Crossing

An Android-first game prototype built with Godot 4.9 dev 1. On Android, the game uses the compatibility renderer with reduced light and decal limits. Rescue two villagers on the far island, fight the Tide Keeper and rekindle the lighthouse. The game runs offline. Spoken lines use the device's English text-to-speech service when available. Captions work without speech.

## Play

- Pick **Story**. Drag on the right to look. Use the left stick to move. Follow the gold marker.
- Facing the broken dock, tap **DRAW**. Outline a wide horizontal rectangle. Leave **Span** selected, then tap **Materialize**. Walk along the new deck. A narrow line makes a tightrope. **Undo** removes the newest creation.
- Find Mara and Finn. Approach each and tap **Rescue**. Face a red eye and tap **FIRE**. The basic shot works immediately. A shape cast as a **Bolt** does triple damage and stays equipped.
- Choose **Fly** to ride your own sketch. Look up and push forward to climb. Tap **LAND** to dismount. A **Drone** follows you and fires at nearby eyes.
- Use **Guard** to block projectiles, or **Drop** to experiment with gravity. Pause with **II**. Tap the quality button to cycle between Balanced, Detail and Battery.
- The **Story** button starts over and replaces the story checkpoint. **Continue story** restores the latest checkpoint, rescues, static creations and equipped bolt. Creative and Arena are separate sessions.
- **Creative** removes enemy attacks. **Arena** adds waves, tougher enemies, recurring bosses and a saved best score.

The sketchbook extrudes up to twelve strokes into 3D. Closed outlines become solids and open paths become strips. The preview rotates. Auto detect uses proportions to suggest a role. Complex self-intersections may need to be redrawn. This prototype has six drawing roles, a compact pair of islands and procedural scenery. Arbitrary semantic recognition, full photorealism, multiplayer and the larger campaign remain future work.

## Build and test

Use the official Godot 4.9 dev 1 editor with matching templates. Import project.godot, then run these commands from the project directory.

```sh
godot --headless --import
godot --headless --fixed-fps 60 -- --test
mkdir -p build
godot --headless --export-debug Android build/Poirix.apk
```

Android export needs a configured Android SDK and JDK. On pushes to main, GitHub Actions downloads and checks the official SHA-512 hashes, plays through the story in a physics test, verifies the signed ARM64 APK, and captures screenshots. The emulator script exercises a cold launch and touch drawing. The debug key is temporary on hosted runners. Uninstalling a previous debug package to resolve a signature mismatch removes its local saves.

Desktop test controls include WASD, drag to look, Space to jump, Tab to draw, E to interact, F to shoot and Esc to pause.

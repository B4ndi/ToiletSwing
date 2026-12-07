# Sticker Book atlas

The circular Shitter and toilet miniatures use one RGBA atlas. A static portrait can be drawn by every tile without running dozens of miniature 3D scenes; inspection, equipped looks, and the spin prize still use the live in-game model.

Regenerate after a skin ID, geometry, or material changes. Run from the project directory in a desktop graphics session, with a fresh Godot data directory and an unused scratch output directory:

```sh
scratch="$(mktemp -d)"
XDG_DATA_HOME="$scratch/data" XDG_CACHE_HOME="$scratch/cache"   godot --path . --rendering-method gl_compatibility --audio-driver Dummy   --resolution 360x600 --fixed-fps 60 -s res://tests/render_skin_stickers.gd   -- --out="$scratch/render"
```

Compare the rendered PNG, then copy `$scratch/render/skin-stickers.png` to `assets/menu/skin-stickers.png` and `$scratch/render/SkinStickerIndex.gd` to the project root. Reimport and run `godot --headless --path . -s res://tests/skin_sticker_atlas.gd`.

The guard also checks the baked SHA-256 of each rider/toilet model and shader source against the current files. The renderer uses the shipped menu preview and materials, stable save-ID order, one fixed camera per category, and a frozen pose with one fixed procedural-texture phase. Rider miniatures crop to their hats, eyes, and chest texture; toilet miniatures keep the complete bowl and plumbing silhouette. Missing, clipped, and identical results are errors. Export twice in the same renderer environment to verify repeatability; different GPUs or Godot releases can differ by individual pixels.

# Ending cinematic

All four Story endings reuse the supplied MASA waiting-area illustration (original WebP). The existing office conversation plays first, including the conditional Miguel encounter and the protection against duplicate appearances. The ending title and subtitle reveal over the illustration after a fade to black. Color modulation and saturation, a fixed screen-space light/vignette and bottom gradient, a slow centered zoom, and sequential text fades distinguish each outcome. The final button marks the ending viewed and returns to the existing main menu; failed saves offer a retry. Selection criteria and Story/Arcade gameplay are unchanged.

- Serbisyong Tapat: warm gold, gentle inward zoom, existing day-summary music.
- Sa Likod ng Papel: muted cool blue, slower inward zoom, quieter slowed summary music.
- Mabuting Hangarin: amber glow, warmer grade, inward zoom, existing menu music.
- Huling Serbisyo: dark nearly monochrome grade, outward zoom, only existing office ambience.

The local audio player uses the Music or Ambience bus and fades in/out; the global sound manager hands off the preceding audio. No new audio assets are required.

## Fast preview (debug builds only)

Run from the project folder, using the installed Godot executable (`godot` below). The preview bypasses the pending-ending requirement and never saves or changes Story progress. It uses neutral fixture dialogue, so it does not simulate the Miguel branch. Click through the conversation to view the illustration, then return to the menu.

```
godot --path . res://scenes/gameplay/ending.tscn -- --ending-preview=serbisyong_tapat
godot --path . res://scenes/gameplay/ending.tscn -- --ending-preview=sa_likod_ng_papel
godot --path . res://scenes/gameplay/ending.tscn -- --ending-preview=mabuting_hangarin
godot --path . res://scenes/gameplay/ending.tscn -- --ending-preview=huling_serbisyo
```

Verify each mood at 1920x1080 and the target display, check shader rendering in GL Compatibility, audio levels/loops, button focus and the normal Friday save/retry flow. The supplied illustration is 1165x657 and scales to the viewport. Do not confuse patch application checks with runtime verification.

# Pelican Ride

A pelican rides a bicycle along a winding road at sunset. This Godot 4 remake is based on ChetasLua's MIT-licensed ASCII original.

## Run locally

From the repository root, run Godot 4.7.2:

```sh
~/.local/bin/Godot --path .
```

Open `project.godot` in the Godot editor to work on the project.

## Controls

| Input | Action |
| --- | --- |
| Drag | Orbit the camera. It returns to its automatic camera path after a pause. |
| Scroll or Up / Down | Adjust pedaling cadence between 12 and 120 RPM. |
| Shift + Scroll | Zoom. |
| Space | Hop and lift the front wheel. |
| W | Wave. |
| S or click the pelican | Squawk and scatter feathers. |
| B or click the bell or handlebars | Ring the bell. |
| F or click the basket or sky | Toss a fish for the pelican to catch. |
| R | Replay the intro reveal. |

## How the scene is built

`main.tscn` loads [ride.gd](scripts/ride.gd), which creates the 3D viewport and HUD, handles input, and keeps the camera, rider, road, and effects in sync. Sound effects are synthesized into short WAV streams at startup.

| Code | Purpose |
| --- | --- |
| [geometry.gd](scripts/geometry.gd) | Shares low-poly unit meshes and caches materials by color, grain, and glow. The builders create a new mesh instance for each part, then scale and orient it into place. Invisible box-shaped areas provide forgiving click targets. |
| [rider.gd](scripts/rider.gd) | Builds the bicycle and pelican as a hierarchy of pivots. Wheel spin and the moving chain follow pedaling, and a two-segment leg pose keeps each foot on its pedal. The wing, head, bill, pouch, and scarf can move independently. |
| [countryside.gd](scripts/countryside.gd) | Builds the road, shoulders, and terrain as strips following a shared centerline. A moving window of chunks keeps geometry bounded during long rides. Scenery is seeded by chunk ID, and layered ridges provide a fixed distant backdrop. |

The rider's local axes are +X forward, +Y up, and +Z toward the starting camera. Travel moves nearby scenery relative to the rider. The slope and curvature of the road turn and lean the bicycle.

## Rendering

The 3D scene renders into a 384 × 256 viewport. The display samples it at pixel centers with nearest-neighbor filtering, then Godot draws the HUD at the main viewport resolution.

| Shader | Purpose |
| --- | --- |
| [paint.gdshader](shaders/paint.gdshader) | Computes warm key and rim lighting from mesh normals. Five diffuse bands and subtle world-space grain give the meshes a low-poly, textured look. Distance haze blends the scenery toward the sunset palette. |
| [dusk.gdshader](shaders/dusk.gdshader) | Uses the camera's view direction to draw a sky gradient, procedural clouds, a striped sun, and stars without textures. |
| [shadow.gdshader](shaders/shadow.gdshader) | Draws a soft elliptical contact shadow on a plane under the bicycle. |
| [cartridge.gdshader](shaders/cartridge.gdshader) | Reduces color to five bits per RGB channel and uses ordered 4 × 4 dithering to break up color bands. The same pattern softens the moving edge of the intro reveal. |

## Web export

The [Pages workflow](.github/workflows/pages.yml) builds the single-threaded Web preset on pull requests and publishes pushes to `main` to GitHub Pages. It keeps `index.html` at a stable URL and names the game assets with the commit SHA so that a newly loaded page requests its matching build.

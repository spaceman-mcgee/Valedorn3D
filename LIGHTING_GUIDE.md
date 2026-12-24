# World lighting and visual benchmark

The main game instances `scenes/presentation/world_lighting.tscn` as **Game › WorldLighting**. The root exposes **Environment Profile**, **Sun Color**, **Sun Energy**, **Sun Elevation**, **Sun Heading**, **MSAA**, **Directional Shadow Distance**, **Shadow Bias**, and **Shadow Normal Bias**. The profile `resources/presentation/daylight.tres` owns ambient light, reflections, exposure, and tonemapping. Runtime code copies the environment so previews and presets can tune their own instance. The equipment preview keeps its own studio world and light rig.

The daylight starting point is #FFF1DA at energy 1.0 and elevation 50°, with #D3DFE7 ambient at 0.45. Sky reflections give metallic surfaces an environment to reflect. Outdoor terrain keeps its existing muted matte palette and shader. Move the sun or replace the environment profile for future time-of-day, weather, and indoor presets. No calendar or weather simulation is connected.

The main orthographic camera remains at size 12 and pitch 55°. Open **Game › Camera**, adjust **Size** and **Pitch Degrees**, and run the benchmark. Size 10 gives more screen space to equipment. Size 14 shows more of the surroundings. Keep 12 as the default while tuning the current prototype.

## Test the same scene

Open `scenes/testing/visual_benchmark.tscn` and press **F6** in a debug build. The fixture uses the live Training Grounds with the current player, bow, arrow, a sword, coins and gems, props, tree, rock, terrain and training dummies. It starts as Ranger. The left panel provides warm daylight, overcast and late-sun presets, sun and camera controls, trail controls, equipment readability and MSAA. Press **F4** to hide the panel. Adventure save/load is disabled in the fixture.

Compatibility is still the project default. MSAA defaults to Off and can be selected independently on the rig or benchmark. Test 4× alongside Off and 2× on your target hardware. For a renderer comparison the same scene can run with either command.

```sh
godot --rendering-method gl_compatibility scenes/testing/visual_benchmark.tscn
godot --rendering-method forward_plus --rendering-driver vulkan scenes/testing/visual_benchmark.tscn
```

Confirm the renderer in the benchmark readout, since Godot can fall back to Compatibility. Forward+ can support SSAO and additional shadow and lighting features, but it requires a compatible RenderingDevice driver. Before switching defaults, check the terrain shader, transparent trails, reflections, shadow stability, GPU frame time and low-end hardware. Project renderer settings remain unchanged.

## Recorded comparison

Godot 4.7.2, Mesa llvmpipe OpenGL 4.5 software rendering. The benchmark used a stationary 1180×812 view, five warm-up frames and 20 wall-clock frame samples per setting. The display could not explicitly change V-Sync.

| Mode | Median frame interval | Tail sample | Approximate rate from median |
| --- | ---: | ---: | ---: |
| Compatibility, MSAA off | 253.9 ms | 278.6 ms | 3.9 fps |
| Compatibility, 4× MSAA | 398.8 ms | 468.9 ms | 2.5 fps |

The tail sample is the 19th of 20 ordered samples. These are short software-renderer observations, not desktop GPU targets. At 4×, thin silhouette edges were smoother. The buffer cost was substantial in software. Shadows use four splits, a 48 m distance, 0.16 depth bias and 1.40 normal bias. An initial lower bias caused striping across surfaces on the test renderer. The revised setup cleared that striping in the recorded view.

The Vulkan Forward+ run failed at initialization because `VK_KHR_surface` was unavailable and Godot fell back to OpenGL. No Forward+ frame time, shadow, material, or SSAO comparison was possible here. Keep Compatibility for now and repeat the desktop GPU comparison before migrating.

[Benchmark captures](docs/visual-benchmark/) include sizes 10, 12 and 14 at pitch 55°, three lighting presets, 4× MSAA, and a 960×540 draw, flight and multishot sequence. The scripted range sweep visited eight aim headings per size. Two headings per size were captured for review. The run registered two target hits and two terrain impacts. Camera elevation can be varied interactively. Only the 55° baseline was captured.

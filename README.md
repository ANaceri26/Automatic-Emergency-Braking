# Automatic emergency braking

The orange car brakes hard. Can the blue car stop in time? Try the same drive on dry pavement, wet pavement and ice, then turn automatic braking off to see what changes.

[![The blue car stopping behind the orange car in RoadRunner](previews/braking.png)](previews/EmergencyBraking.mp4)

**[Watch the 15-second RoadRunner recording](previews/EmergencyBraking.mp4)** | [Dry road animation](previews/dry.gif) | [Wet road animation](previews/wet.gif)

The video follows the blue car in RoadRunner. The animations show both cars from above with their speed and the distance between them. If GitHub shows a file page, choose **Download raw file** to play the MP4.

## Try it in MATLAB

1. On GitHub, select **Code > Download ZIP** and extract the folder.
2. Open MATLAB. Set **Current Folder** to the folder containing `aeb_lab.m`.
3. Type `aeb_lab` in the Command Window and press Enter.
4. Choose **Dry road** and click **Run + animate**. Then click **Compare AEB off**.
5. Repeat with **Wet road** and **Ice: physical limit**.

The lab runs with MATLAB alone. The original tests used R2024a. The live 3D tests used R2026b on an ASUS V16 running Windows 11.

## What happened

The blue car starts at 72 km/h, 42 m behind the orange car. The orange car starts braking at 3 seconds. The blue car estimates how long it has before contact and how much road it needs to stop.

| Surface | Brake command | Minimum bumper gap | Outcome |
|---|---:|---:|---|
| Dry | 4.12 s | 0.659 m | Stopped clear |
| Wet | 1.42 s | 28.625 m | Stopped clear |
| Ice | 0.00 s | Contact | Impact at 32.64 km/h |

Why the larger gap on wet pavement? The controller knows how much grip is available. With less grip it anticipates a longer stopping distance and brakes before the lead car slows down. [See all eight cases](results/case_summary.csv).

## Check the results yourself

Run `aeb_run_tests` in MATLAB. Look for the final **PASS: 8 scenarios** line. The test deliberately tries a missing live car and a recording with its last sample removed. Each should print `FAIL` before the complete example passes.

The eight cases cover dry, wet and icy roads, delayed readings, a sensor outage, a stopped car, a safe following distance and adaptive cruise control.

| What to try | MATLAB command |
|---|---|
| Run one case without animation | `r = aeb_simulate(aeb_config('ice'));` |
| See the results for that run | `r.metrics` |
| Compare 25 combinations of grip and sensor delay | `aeb_sweep` |
| Compare the Simulink model with MATLAB | `run_aeb_simulink('dry')` |

The Simulink check requires Simulink. The [test report](results/TEST_REPORT.txt) lists the runs and the [comparison plot](results/aeb_comparison.png) shows the effect of switching braking off.

## Run or record the 3D version

The [RoadRunner guide](ROADRUNNER_README.md) walks through two ways to run the project.

- **Replay** follows the saved car movements. Run `record_aeb` to create a new 1080p clip.
- **Live braking** reads the orange car's position from RoadRunner. MATLAB decides how hard the blue car should brake every 0.02 seconds.

All three live runs passed. The minimum gaps agreed with MATLAB within 0.001 m. During motion, the lead position arrived one step behind, which caused a temporary difference of up to 0.320 m.

## Change the experiment

Try increasing the time it takes for a sensor reading to arrive. The following change affects only this run.

```matlab
c = aeb_config('dry');
c.sensorDelay = 0.6;
r = aeb_simulate(c);
disp(r.metrics)
```

The model covers straight-line braking and assumes the car knows the road grip. It stops at first contact. It does not model steering, tire slip or crash damage.

## Structure

| File | Role |
|---|---|
| `aeb_config.m` | scenario settings (SI units) |
| `aeb_sensor.m` | gap, closing speed and validity |
| `aeb_controller.m` | warning, emergency brake, ACC, sensor-fault fallback |
| `aeb_plant.m` | first-order brake response, friction limit, longitudinal motion |
| `aeb_simulate.m` | closed loop |
| `build_aeb_model.m` | regenerates `AEB_ClosedLoop_R2024a.slx` |

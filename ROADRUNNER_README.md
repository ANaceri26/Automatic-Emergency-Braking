# Run automatic braking in RoadRunner

## Make your own video

1. Open RoadRunner and create a project using **Base + Add-ons and Scenarios**. Remember the project folder. Close RoadRunner.
2. Open the folder containing `record_aeb.m` in MATLAB. The recording setup uses MATLAB, Automated Driving Toolbox, RoadRunner and RoadRunner Scenario R2026b.
3. Type `record_aeb` and select the RoadRunner project folder from step 1.
4. Wait for **Recording saved**. Open the newest folder under `recordings` and play `EmergencyBraking.mp4`. The full export and sample frames are in `Originals`.

The Windows default installation folder is `C:\Program Files\RoadRunner\R2026b\roadrunner`. If yours is different, pass your installation folder to `record_aeb` in parentheses and single quotes. With the default setup, the camera follows the blue car from 10 m behind and 4.5 m above.

## Play a saved run

The [dry](roadrunner/dry/ego.csv), [wet](roadrunner/wet/ego.csv) and [ice](roadrunner/ice/ego.csv) folders include the road and the positions of both cars every 0.02 seconds. A replay uses those positions. To change how the car brakes, edit the settings in MATLAB and export the run again.

## Export

```matlab
aeb_export_roadrunner(aeb_simulate(aeb_config('dry')))
```

The command writes these files under `roadrunner/dry/`.

| File | Contents |
|---|---|
| `straight_road.xodr` | straight two-lane OpenDRIVE 1.4 road |
| `ego.csv`, `lead.csv` | `time,x,y,z,yaw,pitch,roll` per simulation step (s, m, rad) |
| `replay_info.txt` | case, duration, coordinate notes |

Vehicles are 4.5 m long, positioned at their geometric center, in lane -1 (y = -1.75 m), facing +X. If RoadRunner's car model is positioned from its rear axle, export with an offset so the cars don't look closer than they are: `aeb_export_roadrunner(r, '', 1.4)` (or the fourth argument of `import_aeb_roadrunner`).

## Manual import

1. Scene Editing: File > Import `straight_road.xodr` (OpenDRIVE), keep the original coordinates.
2. Scenario Editing: import `ego.csv` and `lead.csv` as CSV Trajectory.
3. Play. In the dry case the ego starts at x = 0 and the lead at x = 46.5.

## MATLAB import

Create a RoadRunner project with scenario assets. Select its folder when prompted. This example uses the Windows R2026b installation. Adjust the installation path if needed.

```matlab
project = uigetdir(pwd, 'Select the RoadRunner project');
assert(ischar(project), 'Select a project to continue.');
rr = import_aeb_roadrunner(project, 'C:\Program Files\RoadRunner\R2026b\roadrunner', 'dry');
```

Creates a new scene and scenario in the project and imports both trajectories.

For the wet run use `rr = import_aeb_roadrunner(rr, '', 'wet');`. In Scenario Editing, set Max Time to 15 s. Frame both actors and check the gap around 7 s. The recorded centre positions give bumper gaps of 0.659 m dry and 28.625 m wet. [Watch the illustrated dry replay](previews/dry.gif) or [compare the wet case](previews/wet.gif).

Changing anything in the replay does not change the braking. Edit `aeb_config`, rerun, and re-export.

## Live co-simulation

MATLAB and RoadRunner R2026b passed all three live cases on December 12, 2026. The comparison checks the minimum bumper gap and whether contact occurs. The allowed minimum-gap difference is 0.10 m.

| Live run | Samples | End time | Minimum gap | Contact |
|---|---:|---:|---:|---|
| [Dry](results/cosim_dry.txt) | 751 | 15.00 s | 0.659 m | No |
| [Wet](results/cosim_wet.txt) | 751 | 15.00 s | 28.625 m | No |
| [Ice](results/cosim_ice.txt) | 381 | 7.60 s | −0.028 m | Yes |

The minimum gaps differed from MATLAB by about 0.00013 m in each run. While the cars were moving, the lead position read by the behavior tracked the preceding CSV sample. At 16 m/s this one-step delay accounts for the maximum instantaneous gap error of 0.320 m. On ice the negative gap marks the first sampled contact.

Here the controller runs live: RoadRunner moves the lead car, and every step `AEBCosimBehavior.m` reads the lead car's position, runs the same sensor, controller and brake functions as `aeb_simulate`, and moves the ego car. `aeb_run_tests` checks offline that this step-by-step version gives exactly the `aeb_simulate` result.

| File | Role |
|---|---|
| `AEBCosimBehavior.m` | RoadRunner behavior (MATLAB System object) for the ego car |
| `aeb_cosim_init.m`, `aeb_cosim_step.m`, `aeb_cosim_sample.m` | Initialize and advance the controller, then record the final pose at shutdown |
| `run_aeb_cosim.m` | starts the simulation from MATLAB and compares with MATLAB |
| `aeb_cosim_compare.m` | Requires the live lead, a complete run through the end or contact, matching collision status and minimum gap within 0.10 m. Writes `results/cosim_<case>.txt`. |

**One-time setup in RoadRunner:**

1. Run the MATLAB import above for the dry case. Keep the new scene and scenario open.
2. Open **Behaviors** in the Library Browser. Right-click empty space in the asset pane and choose **New > Behavior**. Name it `AEBCosim`. Set Platform to MATLAB/Simulink and File Name to the full path of `AEBCosimBehavior.m`.
3. Select the `Ego_AEB` actor and drag `AEBCosim` onto its Behavior attribute. Leave `Lead` on its CSV trajectory.
4. Simulation settings: step size 0.02 s, stop time 15 s.
5. Save the scenario as `AEB_cosim.rrscenario`.

**Run all three cases** in the same MATLAB window.

```matlab
% Reuse rr from the dry import above.
run_aeb_cosim('dry', rr);
run_aeb_cosim('wet', rr);   % reuse the open session
run_aeb_cosim('ice', rr);   % ice ends in contact in MATLAB too
```

Each command selects the surface. Look for `lead from RoadRunner` and `PASS`. If the controller uses the built-in car instead, check that the orange car is named `Lead` and that only `Ego_AEB` has the new behavior.

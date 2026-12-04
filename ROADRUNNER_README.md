# RoadRunner Replay

Plays back a MATLAB run in RoadRunner as recorded trajectories. The controller still runs in MATLAB, so RoadRunner is only used for 3-D visualization, not co-simulation.

Needs RoadRunner and RoadRunner Scenario. The MATLAB import helper also needs Automated Driving Toolbox.

## Export

```matlab
aeb_export_roadrunner(aeb_simulate(aeb_config('dry')))
```

Pre-exported dry and wet cases are in `roadrunner/`.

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

```matlab
rr = import_aeb_roadrunner('C:\Users\uwinrover\Documents\Projects\DrivingSims3D\RoadRunner', 'C:\Program Files\RoadRunner\R2026b\roadrunner', 'dry');
```

Creates a new scene and scenario in the project and imports both trajectories.

Changing anything in the replay does not change the braking. Edit `aeb_config`, rerun, and re-export.

## Live co-simulation

Here the controller runs live: RoadRunner moves the lead car, and every step `AEBCosimBehavior.m` reads the lead car's position, runs the same sensor, controller and brake functions as `aeb_simulate`, and moves the ego car. `aeb_run_tests` checks offline that this step-by-step version gives exactly the `aeb_simulate` result.

| File | Role |
|---|---|
| `AEBCosimBehavior.m` | RoadRunner behavior (MATLAB System object) for the ego car |
| `aeb_cosim_init.m`, `aeb_cosim_step.m` | the AEB loop one step at a time |
| `run_aeb_cosim.m` | starts the simulation from MATLAB and compares with MATLAB |
| `aeb_cosim_compare.m` | writes `results/cosim_<case>.txt` (PASS if min gap within 0.10 m) |

**One-time setup in RoadRunner:**

1. Create the replay scenario: `rr = import_aeb_roadrunner('C:\Users\uwinrover\Documents\Projects\DrivingSims3D\RoadRunner', 'C:\Program Files\RoadRunner\R2026b\roadrunner', 'dry');`
2. Library Browser: right-click a folder > New > Behavior, name it `AEBCosim`. In its Attributes set Platform = MATLAB/Simulink and File Name = the full path of `AEBCosimBehavior.m`.
3. Select the `Ego_AEB` actor and drag `AEBCosim` onto its Behavior attribute. Leave `Lead` on its CSV trajectory.
4. Simulation settings: step size 0.02 s, stop time 15 s.
5. Save the scenario as `AEB_cosim.rrscenario`.

**Run** (RoadRunner must be started from MATLAB, which `run_aeb_cosim` does):

```matlab
run_aeb_cosim('dry', 'C:\Users\uwinrover\Documents\Projects\DrivingSims3D\RoadRunner', 'C:\Program Files\RoadRunner\R2026b\roadrunner');
run_aeb_cosim('wet', rr);   % reuse the open session
run_aeb_cosim('ice', rr);   % ice ends in contact in MATLAB too
```

The case comes from `run_aeb_cosim` (environment variable `AEB_COSIM_CASE`); when you press Play in RoadRunner yourself, it uses the behavior's `CaseName` (default `dry`). If the behavior can't read the lead car it uses the same lead motion built in and says so in the log (`leadFromRoadRunner = 0`).


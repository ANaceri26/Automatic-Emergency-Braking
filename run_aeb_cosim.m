function result=run_aeb_cosim(caseName,project,installationFolder,scenarioFile,tolerance)
%RUN_AEB_COSIM Run the AEB co-simulation in RoadRunner and compare with aeb_simulate.
% result=run_aeb_cosim('wet','C:\Users\uwinrover\Documents\Projects\DrivingSims3D\RoadRunner','C:\Program Files\RoadRunner\R2026b\roadrunner')
% project: RoadRunner project folder, or an open roadrunner object.
% scenarioFile: scenario whose ego actor uses the AEBCosimBehavior .rrbehavior
%   (default 'AEB_cosim.rrscenario'; see ROADRUNNER_README.md for the one-time setup).
% tolerance: allowed difference in minimum gap, m (default 0.10).
% Writes results/cosim_<case>.txt. Without RoadRunner use aeb_cosim_compare on a saved log.
if nargin<1, caseName='dry'; end
if nargin<3, installationFolder=''; end
if nargin<4 || isempty(scenarioFile), scenarioFile='AEB_cosim.rrscenario'; end
if nargin<5, tolerance=0.10; end
root=fileparts(mfilename('fullpath')); addpath(root);
c=aeb_config(caseName);
setenv('AEB_COSIM_CASE',c.name);
logFile=fullfile(tempdir,'aeb_cosim_log.csv');
if isfile(logFile), delete(logFile); end
if isa(project,'roadrunner')
    rr=project;
elseif isempty(installationFolder)
    rr=roadrunner(project);
else
    rr=roadrunner(project,'InstallationFolder',installationFolder);
end
openScenario(rr,scenarioFile);
ss=createSimulation(rr);
trySet(ss,'StepSize',c.dt);
trySet(ss,'MaxSimulationTime',c.duration);
set(ss,'SimulationCommand','Start');
started=tic; pause(1);
while any(strcmpi(get(ss,'SimulationStatus'),{'Running','Starting','Initializing'})) && toc(started)<300
    pause(0.5);
end
pause(1);                                        % let releaseImpl write the log
assert(isfile(logFile),'AEB:Cosim','No log at %s: did the ego actor use AEBCosimBehavior?',logFile);
result=aeb_cosim_compare(logFile,caseName,tolerance);
end

function trySet(ss,name,value)
try
    set(ss,name,value);
catch err
    warning('AEB:Cosim','Could not set %s (%s). Set it in RoadRunner: Simulation settings.',name,err.message);
end
end

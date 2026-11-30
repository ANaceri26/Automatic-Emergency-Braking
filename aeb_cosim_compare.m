function result=aeb_cosim_compare(logFile,caseName,tolerance,folder)
%AEB_COSIM_COMPARE Compare a co-simulation log with the MATLAB reference run.
% result=aeb_cosim_compare(fullfile(tempdir,'aeb_cosim_log.csv'),'dry')
% Pass when the minimum bumper gap differs by at most tolerance (default 0.10 m)
% and collision / no-collision agrees. Writes <folder>/cosim_<case>.txt (default results/).
% Like aeb_simulate, the co-sim run is judged only up to first contact.
if nargin<3 || isempty(tolerance), tolerance=0.10; end
c=aeb_config(caseName); r=aeb_simulate(c);
L=readtable(logFile);
kc=find(L.gap<=0,1); if isempty(kc), kc=height(L); end
n=min(kc,numel(r.time));
assert(n>1,'AEB:Cosim','Log has %d rows.',height(L));
gapErr=max(abs(L.gap(1:n)-r.gap(1:n)));
result.case=c.name;
result.steps=height(L);
result.leadFromRoadRunner=all(L.leadFromRoadRunner>0);
result.matlabMinGap=r.metrics.minimumGap;
result.cosimMinGap=min(L.gap(1:kc));
result.minGapDiff=abs(result.cosimMinGap-result.matlabMinGap);
result.maxGapError=gapErr;
result.matlabCollision=r.metrics.collision;
result.cosimCollision=L.gap(kc)<=0;
result.tolerance=tolerance;
result.pass=result.minGapDiff<=tolerance && result.matlabCollision==result.cosimCollision;
if nargin<4, folder=fullfile(fileparts(mfilename('fullpath')),'results'); end
if ~exist(folder,'dir'), mkdir(folder); end
f=fopen(fullfile(folder,['cosim_' c.name '.txt']),'w');
assert(f>=0,'AEB:Cosim','Cannot write results.');
cleanup=onCleanup(@()fclose(f));
fprintf(f,['AEB RoadRunner co-simulation vs MATLAB reference\ncase: %s\nsteps logged: %d\n' ...
 'lead read from RoadRunner: %d\nMATLAB min gap: %.3f m\nco-sim min gap: %.3f m\n' ...
 'difference: %.3f m (tolerance %.2f m)\nmax gap error over the run: %.3f m\n' ...
 'collision MATLAB/co-sim: %d/%d\nresult: %s\n'],result.case,result.steps,...
 result.leadFromRoadRunner,result.matlabMinGap,result.cosimMinGap,result.minGapDiff,...
 tolerance,result.maxGapError,result.matlabCollision,result.cosimCollision,...
 pick(result.pass,'PASS','FAIL'));
fprintf('%s co-sim: min gap %.3f m vs MATLAB %.3f m -> %s\n',c.name,result.cosimMinGap,...
 result.matlabMinGap,pick(result.pass,'PASS','FAIL'));
end

function s=pick(tf,a,b)
if tf, s=a; else, s=b; end
end

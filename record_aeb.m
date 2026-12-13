function record_aeb(install)
% Record a Full HD RoadRunner replay. Select an existing RoadRunner project.
if nargin<1, install='C:\Program Files\RoadRunner\R2026b\roadrunner'; end
root=fileparts(mfilename('fullpath'));
project=uigetdir(pwd,'Choose an existing RoadRunner project');
if ~ischar(project), return; end
out=fullfile(root,'recordings',char(datetime('now','Format','yyyyMMdd_HHmmss')));
assert(~isfolder(out),'Recording folder exists. Retry in one second.');
raw=fullfile(out,'Originals');
mkdir(raw);
rr=import_aeb_roadrunner(project,install,'dry');
name='EmergencyBraking';
setCameraMode(rr,"follow",FocusActorID=1,FollowHeight=4.5,FollowDistance=10);
stopTime=15;
samples=[1 4.5 7.2];
simulateScenario(rr,EnableLogging=true,IsBlocking=true,Pacing=1);
exportVideo(rr,VideoFolder=raw,FileName=name,VideoResolution="FullHD");
source=waitForVideo(raw,name);
makeClip(source,out,name,stopTime,samples);
fprintf('Recording saved in %s\n',out);
end

function path=waitForVideo(folder,name)
% Some codecs finish writing the container after exportVideo returns.
timer=tic;
lastSize=0;
while toc(timer)<300
    listing=dir(fullfile(folder,[name '.*']));
    for i=1:numel(listing)
        [~,~,ext]=fileparts(listing(i).name);
        if ~any(strcmpi(ext,{'.avi','.mp4'})), continue; end
        path=fullfile(folder,listing(i).name);
        if listing(i).bytes>0 && listing(i).bytes==lastSize
            try
                reader=VideoReader(path);
                if reader.Duration>0, return; end
            catch
                % Retry until the video index is written.
            end
        end
        lastSize=listing(i).bytes;
    end
    pause(2);
end
error('No readable RoadRunner export for %s in %s.',name,folder);
end

function makeClip(source,out,name,stopTime,samples)
reader=VideoReader(source);
fprintf('%s original: %dx%d, %.2f s\n',name,reader.Width,reader.Height,reader.Duration);
assert(reader.Duration>=stopTime-.25,'RoadRunner stopped early for %s.',name);
assert(reader.Width==1920 && reader.Height==1080,'Unexpected export size for %s.',name);
dest=fullfile(out,[name '.mp4']);
writer=VideoWriter(dest,'MPEG-4');
writer.FrameRate=reader.FrameRate;
writer.Quality=96;
open(writer);
cleanup=onCleanup(@() close(writer));
next=1;
while hasFrame(reader) && reader.CurrentTime<stopTime
    t=reader.CurrentTime;
    frame=readFrame(reader);
    writeVideo(writer,frame);
    if next<=numel(samples) && t>=samples(next)
        imwrite(frame,fullfile(fileparts(source),sprintf('%s_%02d.png',name,next)));
        next=next+1;
    end
end
clear cleanup
check=VideoReader(dest);
assert(abs(check.Duration-stopTime)<.3 && next>numel(samples),'Incomplete clip for %s.',name);
fprintf('Saved %s (%.2f s)\n',dest,check.Duration);
end

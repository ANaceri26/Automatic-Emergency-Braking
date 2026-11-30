classdef AEBCosimBehavior < matlab.System
%AEBCOSIMBEHAVIOR RoadRunner Scenario behavior: the AEB controller drives the ego car live.
% Assign this file to the ego actor through a MATLAB/Simulink .rrbehavior asset
% (see ROADRUNNER_README.md). Each RoadRunner step it reads the lead car's pose,
% runs the same sensor/controller/plant functions as aeb_simulate, and writes the
% ego pose back. Case: environment variable AEB_COSIM_CASE (set by run_aeb_cosim),
% else the CaseName property. Log: <tempdir>/aeb_cosim_log.csv.
% If the lead actor cannot be read it falls back to the built-in lead model (same
% motion as lead.csv) and says so in the log.
    properties
        CaseName='dry';
        OriginOffset=0;   % m the RoadRunner origin sits behind the vehicle centre
    end
    properties (Access=private)
        ScenarioSim; ActorSim; LeadSim; Pose0; St; LeadSource=0; Warned=false;
        LastLeadX=NaN; LastT=NaN;
    end
    methods (Access=protected)
        function setupImpl(obj)
            addpath(fileparts(mfilename('fullpath')));
            obj.ScenarioSim=Simulink.ScenarioSimulation.find('ScenarioSimulation','SystemObject',obj);
            obj.ActorSim=Simulink.ScenarioSimulation.find('ActorSimulation','SystemObject',obj);
            name=getenv('AEB_COSIM_CASE');
            if isempty(name), name=obj.CaseName; end
            obj.St=aeb_cosim_init(aeb_config(name));
            obj.Pose0=obj.ActorSim.getAttribute('Pose');
            obj.LeadSim=obj.findLead();
            obj.LeadSource=~isempty(obj.LeadSim);
            fprintf('AEBCosimBehavior: case %s, lead from %s.\n',name,...
                pick(obj.LeadSource,'RoadRunner','built-in model'));
        end
        function stepImpl(obj,~)
            T=obj.ScenarioSim.get('SimulationTime');
            lead=[];
            if obj.LeadSource
                try
                    pose=obj.LeadSim.getAttribute('Pose');
                    x=pose(1,4)+obj.OriginOffset;
                    try
                        v=norm(obj.LeadSim.getAttribute('Velocity'));
                    catch
                        v=(x-obj.LastLeadX)/(T-obj.LastT);
                        if ~isfinite(v), v=obj.St.s(4); end
                    end
                    lead=[x;v]; obj.LastLeadX=x; obj.LastT=T;
                catch err
                    obj.LeadSource=false;
                    warning('AEBCosimBehavior:lead','Lost the lead actor (%s); using the built-in model.',err.message);
                end
            end
            obj.St=aeb_cosim_step(obj.St,T,lead);
            pose=obj.Pose0;
            pose(1,4)=obj.St.s(1)-obj.OriginOffset;
            obj.ActorSim.setAttribute('Pose',pose);
            try
                obj.ActorSim.setAttribute('Velocity',[obj.St.s(2) 0 0]);
            catch
                % velocity is only for wheel animation
            end
        end
        function releaseImpl(obj)
            if isempty(obj.St), return; end
            n=obj.St.k-1;
            L=array2table([obj.St.log(1:n,:),repmat(double(obj.LeadSource),n,1)],'VariableNames',...
                {'time','egoX','egoV','leadX','leadV','egoA','zGap','zClosing','zValid',...
                 'cmd','mode','gap','leadFromRoadRunner'});
            writetable(L,fullfile(tempdir,'aeb_cosim_log.csv'));
        end
    end
    methods (Access=private)
        function h=findLead(obj)
            % Any other actor in the scenario is taken as the lead car.
            h=[]; actors={};
            try
                actors=obj.ScenarioSim.get('ActorSimulation');
            catch
                try, actors=Simulink.ScenarioSimulation.find('ActorSimulation'); catch, end %#ok<NOCOM>
            end
            if ~iscell(actors), actors=num2cell(actors); end
            myId=obj.ActorSim.getAttribute('ID');
            for i=1:numel(actors)
                try
                    if ~isequal(actors{i}.getAttribute('ID'),myId), h=actors{i}; return; end
                catch
                end
            end
        end
    end
end

function s=pick(tf,a,b)
if tf, s=a; else, s=b; end
end

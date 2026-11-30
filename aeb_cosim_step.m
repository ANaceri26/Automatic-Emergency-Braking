function st=aeb_cosim_step(st,T,lead)
%AEB_COSIM_STEP Advance the AEB loop to simulation time T (RoadRunner co-simulation).
% st   = aeb_cosim_init(c), updated in place
% T    = current RoadRunner simulation time (s)
% lead = [x; v] of the lead car centre measured at time T, or [] to keep the
%        built-in lead model (the same one aeb_simulate uses).
% Runs as many c.dt steps as needed to reach T, then stores the measured lead
% state for the next step. Ego state after the call: st.s(1:2) = [x; v].
% Fed with the lead from aeb_simulate it reproduces aeb_simulate exactly.
if nargin<3, lead=[]; end
target=round(T/st.c.dt)+1;
while st.k<target
    st=advance(st);
end
if ~isempty(lead), st.s(3:4)=lead(:); end
end

function st=advance(st)
k=st.k; s=st.s; c=st.c; N=numel(st.t);
if k<=N, n=st.noise(k,:)'; tk=st.t(k); else, n=[0;0;1]; tk=(k-1)*c.dt; end
if mod(k-1,st.sampleEvery)==0, st.held=aeb_sensor(s,n,c.carLength); end
st.history(k,:)=st.held';
z=st.initial;
if k>st.delay, z=st.history(k-st.delay,:)'; end
[u,st.memory]=aeb_controller(z,s(2),st.p,st.memory);
gap=s(3)-s(1)-c.carLength;
st.log(k,:)=[tk,s',z',u(1),u(2),gap];
if gap<=0, st.contact=true; end
st.s=aeb_plant(s,u(1),tk,st.p);
st.k=k+1;
end

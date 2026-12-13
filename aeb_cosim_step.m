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
[st,cmd,tk]=aeb_cosim_sample(st);
st.s=aeb_plant(st.s,cmd,tk,st.p);
st.k=st.k+1;
end

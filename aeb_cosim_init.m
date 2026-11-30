function st=aeb_cosim_init(c)
%AEB_COSIM_INIT State for running the AEB loop one step at a time (RoadRunner co-simulation).
% Same initial conditions, noise and parameters as aeb_simulate(c). Use with aeb_cosim_step.
if nargin==0, c=aeb_config; end
[t,noise]=aeb_inputs(c); p=aeb_parameters(c);
initial=[c.initialGap;c.egoSpeed-c.leadSpeed;1];
st.c=c; st.p=p; st.t=t; st.noise=noise;
st.k=1;                                         % index of the current state
st.s=[0;c.egoSpeed;c.initialGap+c.carLength;c.leadSpeed;0];
st.initial=initial; st.held=initial; st.memory=[0;initial(1:2);0;1];
st.sampleEvery=round(c.sensorPeriod/c.dt); st.delay=round(c.sensorDelay/c.dt);
st.history=repmat(initial',numel(t),1);
% log columns: time, ego x, ego v, lead x, lead v, ego a, sensed gap, sensed closing,
% valid, commanded accel, mode, true bumper gap
st.log=nan(numel(t),12);
st.contact=false;
end

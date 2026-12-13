function [st,cmd,tk]=aeb_cosim_sample(st)
%AEB_COSIM_SAMPLE Record the current state without advancing the vehicle.
% The last RoadRunner callback has no following step to log it. Use this
% same sampling path on a copy at shutdown, including the last live lead.
k=st.k; s=st.s; c=st.c; N=numel(st.t);
if k<=N, n=st.noise(k,:)'; tk=st.t(k); else, n=[0;0;1]; tk=(k-1)*c.dt; end
if mod(k-1,st.sampleEvery)==0, st.held=aeb_sensor(s,n,c.carLength); end
st.history(k,:)=st.held';
z=st.initial;
if k>st.delay, z=st.history(k-st.delay,:)'; end
[u,st.memory]=aeb_controller(z,s(2),st.p,st.memory);
cmd=u(1);
gap=s(3)-s(1)-c.carLength;
st.log(k,:)=[tk,s',z',cmd,u(2),gap];
if gap<=0, st.contact=true; end
end

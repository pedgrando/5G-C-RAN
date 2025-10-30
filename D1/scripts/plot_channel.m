clear

%% Channel properties
tau0 = [0];
tau  = [0,0.5,1,1.5,2];      
A_0  = [1];
A_1  = [1,0.1,0.1,0.1,0.1];  
A_2  = [1,0.8,0.6,0.4,0.2];  
A_3  = [1,0.8,0.8,0.8,0.8];  
Ts   = 0.05e-6;                 % Sampling period
L    = 4;                       % Length of the impulse response
m    = -L:1:L;                  % Time samples
t_us = m*(Ts*1e6);              % Time in microseconds

h0 = filtre_canal(m,A_0,tau0,Ts,L);
h0_norm = h0/norm(h0);

h1 = filtre_canal(m,A_1,tau,Ts,L);
h1_norm = h1/norm(h1);

h2 = filtre_canal(m,A_2,tau,Ts,L);
h2_norm = h2/norm(h2);

h3 = filtre_canal(m,A_3,tau,Ts,L);
h3_norm = h3/norm(h3);

%% Plot
fig = figure;
hold on;
grid on;
plot(t_us,h1_norm);
plot(t_us,h2_norm);
plot(t_us,h3_norm);
legend("Channel 1","Channel 2","Channel 3");
title("Channels' impulse response");
line_hdl = get(gca,'children');
set(line_hdl,{'marker'},{'s';'d';'o'})
set(line_hdl,'linewidth',1)
xlabel("Time (\mus)");
ylabel("Amplitude");
filename = sprintf('./plots/channels.fig');
savefig(fig,filename)
hold off


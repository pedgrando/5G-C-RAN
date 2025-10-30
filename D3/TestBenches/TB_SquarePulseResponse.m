%% Testbench for the channel response
%%
%% This simulation tests and time response of a rectangular optical pulse signal
%% after passing through the channel with attenuation and chromatic dispersion.
%%

clear

%% Simulation parameters
Att = 0;       % Attenuation of the signal (dB/km)
L   = 1000;    % Channel length (km)

%% Input electrical signal
Bw  = 10e9;                          % electrical bandwidth (Hz)
Fs  = 4*Bw;                          % sampling frequency (Hz)
T1  = 1/Fs;                          % sample period (s)

% Digital pulse
Ns   = 2^12;                               % number of samples
Nsig = 32;                                 % number of samples in the signal
A    = 1;                                  % pulse amplitude (a.u.)
t    = -T1*(Ns/2):T1:T1*(Ns/2 - 1);        % time vector (s)
S1   = A * (t >= 0 & t <= T1*Nsig);        % square pulse

%% Channel
% Vars

% Params
channel = make_channel();
channel.Att = Att;              % fiber attenuation (dB/km)
channel.L   = L;                % fiber length (km)

% Simulation
[S2,T2] = TXRX_channel(S1,T1,Bw,channel);

%% Plot
clf                         
hold on
LW   = 1.4;                 
FS   = 14;                  

% Time domain plot 
t1 = t.' * 1e9; % (ns)
t2 = t1;

plot(t1, abs(S1).^2, 'b', ...               % optical power before channel
     t2, abs(S2).^2, 'r', ...               % optical power after channel
     'LineWidth', LW)
xlabel('Time (ns)'),  ylabel('Optical power (a.u.)')
title('Temporal response'), grid on
legend('Before fiber','After fiber'), xlim([-2 2])
%legend('Before fiber','After fiber','Photodiode output')
set(gca,'FontSize',FS)

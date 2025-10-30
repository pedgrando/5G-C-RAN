%% Testbench for the time-domain response of a directly-modulated laser link
%%
%% Simulates a 4-symbol OOK burst at 1 Gb/s, drives a simple DML with four
%% bias currents and propagates over 0 km or 20 km.
%% Plots compare (i) two bias currents back-to-back and (ii) the same bias
%% current before and after the 20 km fibre to visualise extinction-ratio
%% changes and dispersion-induced waveform distortion.

clear

%% Simulation parameters
Idc_sim = 2;                % Direct modulation bias current {1: Ith-2 mA, 2: Ith mA, 3: Ith+5 mA}
norm    = 0;                % Signal temporal reponse normalization {0: false, 1: true}

%% Input electrical signal
Bw  = 1e9;                           % electrical bandwidth (Hz)
Fs  = 4*Bw;                          % sampling frequency (Hz)
Ts  = 1/Fs;                          % sample period (s)

% OOK signal
Nsym    = 500;                         % number of symbols per simulation
Fsym    = Bw;                          % symbol rate (Hz)
Tsym    = 1/Fsym;                      % symbol period (s)

%% Simulation of different optical powers at different fiber lengths
% Vars
I_th = 7;                              % threshold current (mA)
Idc  = I_th + [-2 0 5 10 15 20];             % bias current (mA)
Imod = 5;                              % modulation current (mA)
L    = [0 20];                         % fiber length (km)

% Simulation
Signals = cell(length(Idc),length(L));
bits_tx  = randi([0 1], Nsym, 1);   % random bit stream
while (sum(bits_tx) == 0)
    bits_tx  = randi([0 1], Nsym, 1);   % random bit stream
end
for i = 1:length(Idc)
  
  bits_mod = (Idc(i) + Imod * bits_tx) * 1e-3; % modulated signal (A)

  % Laser
  laser = make_laser_simple('v', 193.1e12, 'B_e', Bw);
  [S1,T1,power1] = TX_optical_dml(bits_mod, Tsym, laser);

  for j = 1:length(L)

    % Fiber optic channel
    if L(j) == 0
      S2 = S1; T2 = T1;                             % no channel
    else
      Att = 0.1;
      channel = make_channel('Att', Att, 'L', L(j)); 
      [S2, T2] = TXRX_channel(S1, T1, Bw, channel); % pass through channel
    end

    % Photodetector
    q   = 1.6e-19;                    % electron charge (C)
    R   = 1;                          % responsivity (A/W)
    Nqn = q / (2*R);                  % quantum noise (W/Hz)
    photodetector = make_photodetector('sensitivity', R, 'B_e', Bw);
    [Sout,Tout,power2,SNRout] = RX_photodetector(S2, T2, Nqn, photodetector);
    
    Signals{i,j} = {Sout, (0:length(Sout)-1)*Tout};
  
  end

end

%% Plot
clf; hold on;
LW   = 1.4;
FS   = 14;
yLab = 'Photocurrent (A)';
if norm, yLab = 'Normalised amplitude'; end

y    = Signals{Idc_sim,2}{1};          % choose bias Idc_sim, L=20 km
tvec = Signals{Idc_sim,2}{2};
Tout = tvec(2) - tvec(1);
sps  = round(Tsym / Tout);

wind = buffer(y, 2*sps, sps, 'nodelay');
t_eye = ((0:2*sps-1)*Tout - Tsym) * 1e9; % ns

plot(t_eye, wind, 'b', 'LineWidth', LW);
xlabel('Time (ns)'); ylabel(yLab);
title(sprintf('Eye Diagram: Idc = %.1f mA, L = %d km', Idc(Idc_sim), L(2)));
grid on; set(gca,'FontSize',FS);
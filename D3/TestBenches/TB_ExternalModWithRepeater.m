%% Testbench for the BER of an external modulated laser with a fiber optic channel
%% and a repeater architecture
%%
%% This testbench simulates the transmission of an OOK signal through an
%% external modulated laser and a photodetector. The BER is calculated
%% based on the received signal. The simulation includes a fiber optic 
%% channel with attenuation and chromatic dispersion. Two types of
%% architectures are compared, 100 km fiber channel and a 
%% 50 km fiber - signal repeater - 50 km fiber channel.
%%

clear

%% Simulation parameters
simulation_type = 2; % 1: Same TX power ; 2: Same RX power

%% Input electrical signal
Bw  = 10e9;                          % electrical bandwidth (Hz)
Fs  = 4*Bw;                          % sampling frequency (Hz)
Ts  = 1/Fs;                          % sample period (s)

% OOK signal
Nsym    = 2^22;                      % number of symbols per simulation
Fsym    = Bw;                        % symbol rate (Hz)
Tsym    = 1/Fsym;                    % symbol period (s)

%% Simulation of different optical powers
% Vars
Att  = 0.2;                          % channel attenuation (dB/km)
L    = 100;                          % fiber length (km)
if simulation_type == 1
    Popt_range = -35:0.4:-29;        % laser power (dBm) for equal TX power
else
    %Popt_range = -35:0.4:-29;         % laser power (dBm) for equal RX power
    Popt_range = -20:0.4:-14;
end
Popt  = L*Att + Popt_range;          % laser power (dBm)
BER   = zeros(2, length(Popt));      % bit error rate
OSR   = Fs/Fsym;                     % oversampling ratio
BER_fin = 0;

% Simulation
for i = 1:length(Popt)
  
  %% Common parameters
  bits_tx = randi([0 1], Nsym, 1);       % random bit stream
  
  % Laser
  mod  = 'I';                            % modulation format
  laser = make_emlaser('P_opt_dBm', Popt(i), 'modulation', mod);
  [S1,T1,power1] = TX_optical_eml(bits_tx, Tsym, laser);
    
  % Oversample signal
  S1 = repelem(S1, OSR);             % resample to Fs
  T1 = Tsym / OSR;                   % sample period (s)

  % Quantum noise
  q   = 1.6e-19;                    % electron charge (C)
  R   = 1;                          % responsivity (A/W)
  Nqn = q / (2*R);                  % quantum noise (W/Hz)

  %% First architecture: 100 km fiber channel

  % Channel
  channel                   = make_channel('Att', Att, 'L', L); 
  [S2, T2]                  = TXRX_channel(S1.', T1, Bw, channel); 
  photodetector             = make_photodetector('sensitivity', R, 'B_e', Bw);
  [Sout,Tout,power2,SNRout] = RX_photodetector(S2, T2, Nqn, photodetector);

  % BER calculation
  Smat     = reshape(Sout, OSR, Nsym); % reshape to symbols
  y        = mean(Smat, 1);            % average over samples
  thr      = (max(y) + min(y)) / 2;    % threshold 
  bits_rx  = y > thr;                  % received bits
  bits_rx  = bits_rx(:);               % column vector
  BER(1,i) = sum(bits_tx ~= bits_rx) / Nsym; 

  % Power consumption
  display(sprintf('Popt %.1f dBm | plain 100 km | BER %.2e | P_diss %.2f W', ...
        Popt(i), BER(1,i), power1+power2*1e-3));

  %% Second architecture: 50 km fiber - signal repeater - 50 km fiber channel

  % First 50 km fiber channel
  power1_1              = power1;
  channel               = make_channel('Att', Att, 'L', L/2); 
  [S2, T2]              = TXRX_channel(S1.', T1, Bw, channel);
  photodetector         = make_photodetector('sensitivity', R, 'B_e', Bw);
  [S3,T3,power2_1,SNR3] = RX_photodetector(S2, T2, Nqn, photodetector);

  % Repeater
  Smat     = reshape(S3, OSR, Nsym);   % reshape to symbols
  y        = mean(Smat, 1);            % average over samples
  thr      = (max(y) + min(y)) / 2;    % threshold 
  bits_rx  = y > thr;                  % received bits
  bits_rx  = bits_rx(:);               % column vector

  % Resend
  if simulation_type == 1
    Popt_repeater = Popt(i);           % same TX power
  elseif simulation_type == 2
    Popt_repeater = Popt(i) - Att*L/2; % same RX power
  end
  laser_repeater = make_emlaser('P_opt_dBm', Popt(i), 'modulation', mod);
  [S4,T4,power1_2] = TX_optical_eml(bits_rx, Tsym, laser_repeater);

  % Oversample signal
  S4 = repelem(S4, OSR);             % resample to Fs
  T4 = Tsym / OSR;                   % sample period (s)

  % Second 50 km fiber channel
  channel                     = make_channel('Att', Att, 'L', L/2);
  [S5, T5]                    = TXRX_channel(S4.', T4, Bw, channel);
  photodetector               = make_photodetector('sensitivity', R, 'B_e', Bw);
  [Sout,Tout,power2_2,SNRout] = RX_photodetector(S5, T5, Nqn, photodetector);

  % BER calculation
  Smat     = reshape(Sout, OSR, Nsym); % reshape to symbols
  y        = mean(Smat, 1);            % average over samples
  thr      = (max(y) + min(y)) / 2;    % threshold
  bits_rx  = y > thr;                  % received bits
  bits_rx  = bits_rx(:);               % column vector
  BER(2,i) = sum(bits_tx ~= bits_rx) / Nsym;

  % Power consumption
  power1 = power1_1 + power1_2;        % total power of the repeater
  power2 = power2_1 + power2_2;        % total power of the photodetector
  display(fprintf('Popt %.1f dBm | 50+RPT+50 km | BER %.2e | P_diss %.2f W\n', ...
          Popt(i), BER(2,i), power1+power2*1e-3));
  
end

%% Plot
clf  
hold on;   
LW = 1.4;   FS = 14;

semilogy(Popt, BER(1,:), '-o', 'LineWidth', LW);         % 100 km
%semilogy(Popt, BER(2,:), '-s', 'LineWidth', LW);         % 2×50 km + RPT

xlabel('Launch optical power  P_{opt}  (dBm)', 'FontSize', FS);
ylabel('Bit-error rate',                         'FontSize', FS);
set(gca, 'FontSize', FS, 'YScale','log');
grid on;  

legend({'100 km single span', '50 km + Repeater + 50 km'}, ...
       'Location','southwest');

if simulation_type == 1
    modeStr = 'equal TX power';
else
    modeStr = 'equal RX power';
end
title(sprintf('OOK, 10 Gb/s — %s', modeStr), 'FontSize', FS);

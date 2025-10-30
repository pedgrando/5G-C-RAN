%% Testbench for the BER of an external modulated laser with a fiber optic channel
%%
%% This testbench simulates the transmission of an OOK signal through an
%% external modulated laser and a photodetector. The BER is calculated
%% based on the received signal of constant power. The simulation includes 
%% a fiber optic channel with attenuation and chromatic dispersion. The 
%% simulation is used to test the maximum length of the fiber optic link
%% before BER degradation.
%%

clear

%% Simulation parameter
test_frequency = 2;                  % test frequency (1: 2.5 GHz, 2: 10 GHz)

%% Input electrical signal
Bws = [2.5e9 10e9];                  % electrical bandwidths (Hz)
Bw  = Bws(test_frequency);           % electrical bandwidth (Hz)
Fs  = 4*Bw;                          % sampling frequency (Hz)
Ts  = 1/Fs;                          % sample period (s)

% OOK signal
Nsym    = 2^22;                        % number of symbols per simulation
Fsym    = Bw;                          % symbol rate (Hz)
Tsym    = 1/Fsym;                      % symbol period (s)

%% Simulation of different optical powers
% Vars
Popt = -28:0.4:-18;            % laser power (dBm)
BER  = zeros(length(Popt), 1); % bit error rate
OSR  = Fs/Fsym;                % oversampling ratio

% Simulation
for i = 1:length(Popt)

  bits_tx = randi([0 1], Nsym, 1);       % random bit stream

  % Laser
  mod  = 'I';                        % modulation format
  laser = make_emlaser('P_opt_dBm', Popt(i), 'modulation', mod);
  [S1,T1,power1] = TX_optical_eml(bits_tx, Tsym, laser);

  S1 = repelem(S1, OSR);             % resample to Fs
  T1 = Tsym / OSR;                   % sample period (s)

  % Photodetector
  q   = 1.6e-19;                    % electron charge (C)
  R   = 1;                          % responsivity (A/W)
  Nqn = q / (2*R);                  % quantum noise (W/Hz)
  photodetector = make_photodetector('sensitivity', R, 'B_e', Bw);
  [Sout,Tout,power2,SNRout] = RX_photodetector(S1, T1, Nqn, photodetector);

  % BER calculation
  Smat = reshape(Sout, OSR, Nsym); % reshape to symbols
  y    = mean(Smat, 1);            % average over samples
  thr  = (max(y) + min(y)) / 2;    % threshold (maximum likelihood for equally likely bits)

  bits_rx = y > thr;                       % received bits
  bits_rx = bits_rx(:);                    % column vector

  % Calculate BER
  BER(i) = sum(bits_tx ~= bits_rx) / Nsym; 

end

%% Plot
clf                         
hold on
LW   = 1.4;                 
FS   = 14;                  

semilogy(Popt, BER, 'o-', 'LineWidth', LW);
xlabel('Optical power (dBm)', 'FontSize', FS);
ylabel('Bit error rate', 'FontSize', FS);
set(gca, 'FontSize', FS, 'YScale', 'log');
title(sprintf('OOK back-to-back, R_b = %.1f Gb/s', Bw/1e9));
grid on


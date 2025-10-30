%% Testbench for the BER of an external modulated laser with a fiber optic channel
%% and equalization at the receiver
%%
%% This testbench simulates the transmission of an OOK signal through an
%% external modulated laser and a photodetector. The BER is calculated
%% based on the received signal. The simulation includes a fiber optic 
%% channel with attenuation and chromatic dispersion. The testbench
%% compares the performance of the normal transmission over a 100 km fiber
%% with the performance of a transmission equalized by at the receiver
%%

clear

simulation_type = 1;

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
Popt  = L*Att + -25:1:15;            % laser power (dBm)
BER   = zeros(2, length(Popt));      % bit error rate
OSR   = Fs/Fsym;                     % oversampling ratio


% Simulation
for i = 1:length(Popt)

  %% Channel transfer function estimation
  dfe_order = 33;
  dfe_margin = 111;
  pulse_length = (dfe_order + dfe_margin)*OSR;
  pulse = zeros(pulse_length, 1); % pulse response
  pulse(1) = 1;                     

  mod       = 'I';
  laser     = make_emlaser('P_opt_dBm', Popt(i), 'modulation', mod);
  [Sp,Tp,~] = TX_optical_eml(pulse, Tsym/OSR, laser);
  channel   = make_channel('Att', Att, 'L', L);
  [Sp,Tp]   = TXRX_channel(Sp.', Tp, Bw, channel);
  photodetector = make_photodetector('sensitivity', 1, 'B_e', Bw);
  [Sout,Tout,~,~] = RX_photodetector(Sp, Tp, 0, photodetector);

  h = Sout(1:OSR:end);           % downsample to symbols
  [~,index] = max(abs(h));       % find maximum index
  if index + dfe_order - 1 > length(h)
    i = i - 1;
    continue;
  end
  h = h(index : index + dfe_order - 1); 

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

  % Equalization (Decision Feedback Equalizer)
  h0 = h(1);
  c0 = 1 / h0;
  b  = -h(2:dfe_order) / h0;

  y_dfe    = y(index:end);
  bits_dfe = bits_tx(index:end);
  Nsym_dfe = length(y_dfe);

  bits_est = zeros(Nsym_dfe, 1);
  for n = 1:Nsym_dfe
    eq = c0 * y_dfe(n);
    max_k = min(n-1, dfe_order-1);
    if max_k >= 1
      eq = eq + b(1:max_k).' * bits_est(n - (1:max_k));
    end
    bits_est(n) = eq > 0.5;  % decision
  end

  BER(2,i) = sum(bits_dfe ~= bits_est) / Nsym_dfe; 

  % Feedback print
  display(sprintf('Popt %.1f dBm | BER %.2e | BER_DFE %.2e', ...
        Popt(i), BER(1,i), BER(2,i)));
  
end



%% Plot
clf  
hold on;   
LW = 1.4;   FS = 14;

semilogy(Popt, BER(1,:), '-o', 'LineWidth', LW);         % 100 km
semilogy(Popt, BER(2,:), '-s', 'LineWidth', LW);         % 2×50 km + RPT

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

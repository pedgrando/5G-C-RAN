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

%% Simulation of different optical powers at different fiber lengths
% Vars
Popts = {[-24.6 -22.6] ; [-21.6 -19.6]};    % laser power for a back-to-back BER of 1e-3 and 1e-6
Popt  = Popts{test_frequency};          % laser power (dBm)
L     = 1:10:100;                        % fiber length (km)
BER   = zeros(length(Popt), length(L)); % bit error rate
OSR   = Fs/Fsym;                        % oversampling ratio

% Simulation
for i = 1:length(Popt)
  
  bits_tx = randi([0 1], Nsym, 1);       % random bit stream

  % Laser
  mod  = 'I';                            % modulation format
  laser = make_emlaser('P_opt_dBm', Popt(i), 'modulation', mod);
  [S1,T1,power1] = TX_optical_eml(bits_tx, Tsym, laser);
    
  S1 = repelem(S1, OSR);             % resample to Fs
  T1 = Tsym / OSR;                   % sample period (s)

  for j = 1:length(L)

    % Fiber optic channel
    Att = 0;                          % attenuation (dB/km) -> for constant power at receiver
    channel = make_channel('Att', Att, 'L', L(j)); 

    [S2, T2] = TXRX_channel(S1.', T1, Bw, channel); % pass through channel

    % Photodetector
    q   = 1.6e-19;                    % electron charge (C)
    R   = 1;                          % responsivity (A/W)
    Nqn = q / (2*R);                  % quantum noise (W/Hz)
    photodetector = make_photodetector('sensitivity', R, 'B_e', Bw);
    [Sout,Tout,power2,SNRout] = RX_photodetector(S2, T2, Nqn, photodetector);

    % BER calculation
    Smat = reshape(Sout, OSR, Nsym); % reshape to symbols
    y    = mean(Smat, 1);            % average over samples
    thr  = (max(y) + min(y)) / 2;    % threshold (maximum likelihood for equally likely bits)

    bits_rx = y > thr;                       % received bits
    bits_rx = bits_rx(:);                    % column vector

    % Calculate BER
    BER(i,j) = sum(bits_tx ~= bits_rx) / Nsym; 

  
  end

  % Power consumption
  display(sprintf('Popt = %.1f dBm, L = %d km, BER = %.2e, Dissipation = W', Popt(i), L(j), BER(i,j), power1 + power2*1e-3));

end

%% Plot
clf                         
hold on
LW   = 1.4;                 
FS   = 14;                  

for k = 1:numel(Popt)
    semilogy(L, BER(k,:), 'o-', 'LineWidth', LW);   
end

xlabel('Fiber length  L  (km)', 'FontSize', FS);
ylabel('Bit-error rate',        'FontSize', FS);
set(gca, 'FontSize', FS, 'YScale', 'log');
grid on
ylim([0.5e-6 1e-1]);                                  

lgd = arrayfun(@(p)sprintf('P_{opt} = %.1f dBm',p), Popt,...
               'UniformOutput',false);
legend(lgd, 'Location','southwest');
title(sprintf('OOK, R_b = %.1f Gb/s', Bw/1e9));

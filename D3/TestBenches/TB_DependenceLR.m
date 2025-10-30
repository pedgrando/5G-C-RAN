%% Testbench for the BER of an external modulated laser with a fiber optic 
%% channel for different photodetector responsivities
%%
%% This testbench simulates the transmission of an OOK signal through an
%% external modulated laser and a photodetector. The BER is calculated
%% based on the received signal of constant power. The simulation includes 
%% a fiber optic channel with attenuation and chromatic dispersion. The 
%% simulation is used to check the depedence between the maximum transmission
%% length and the responsivity of the photodetector
%%

clear

%% Input electrical signal
Bw  = 10e9;                          % electrical bandwidth (Hz)
Fs  = 4*Bw;                          % sampling frequency (Hz)
Ts  = 1/Fs;                          % sample period (s)

% OOK signal
Nsym    = 2^22;                        % number of symbols per simulation
Fsym    = Bw;                          % symbol rate (Hz)
Tsym    = 1/Fsym;                      % symbol period (s)

%% Simulation of different optical powers at different fiber lengths
% Vars
Popt  = -21;                            % laser power (dBm)
L     = 1:10:100;                       % fiber length (km)
OSR   = Fs/Fsym;                        % oversampling ratio
R     = [0.9:0.1:1.4];                  % responsivity (A/W)
BER   = zeros(length(R), length(L));    % bit error rate

% Simulation
for i = 1:length(R)
  
  bits_tx = randi([0 1], Nsym, 1);       % random bit stream

  % Laser
  mod  = 'I';                            % modulation format
  laser = make_emlaser('P_opt_dBm', Popt, 'modulation', mod);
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
    Nqn = q / (2*R(i));               % quantum noise (W/Hz)
    photodetector = make_photodetector('sensitivity', R(i), 'B_e', Bw);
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

end

%% Plot
clf                         
hold on
LW   = 1.4;                 
FS   = 14;                  

for k = 1:numel(R)
    semilogy(L, BER(k,:), 'o-', 'LineWidth', LW);   
end

xlabel('Fiber length  L  (km)', 'FontSize', FS);
ylabel('Bit-error rate',        'FontSize', FS);
set(gca, 'FontSize', FS, 'YScale', 'log');
grid on

lgd = arrayfun(@(p)sprintf('R = %.1f A/W',p), R,...
               'UniformOutput',false);
legend(lgd, 'Location','southeast');
title(sprintf('OOK over fiber, R_b = %.1f Gb/s, P_{opt} = %.1f dBm', Bw/1e9, Popt));

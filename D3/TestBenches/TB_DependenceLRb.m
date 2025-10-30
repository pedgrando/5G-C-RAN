%% Testbench for the BER of an external modulated laser with a fiber optic 
%% channel for different electrical bandwidths 
%%
%% This testbench simulates the transmission of an OOK signal through an
%% external modulated laser and a photodetector. The BER is calculated
%% based on the received signal of constant power. The simulation includes 
%% a fiber optic channel with attenuation and chromatic dispersion. The 
%% simulation is used to check the depedence between the maximum transmission
%% distance and the electrical bandwidth.
%%

clear

%% Input electrical signal
Bw    = [2.5 5 7.5 10] * 1e9;        % electrical bandwidth (Hz)
Popt  = -23;                         % laser power (dBm)
L     = 1:10:100;                    % fiber length (km)
  

% Simulation
BER = zeros(length(Bw), length(L)); % bit error rate
for i = 1:length(Bw)
  % Signal generation
  Fs  = 4*Bw(i);                       % sampling frequency (Hz)
  Ts  = 1/Fs;                          % sample period (s)

  % OOK signal
  Nsym    = 2^22;                        % number of symbols per simulation
  Fsym    = Bw(i);                       % symbol rate (Hz)
  Tsym    = 1/Fsym;                      % symbol period (s)

  %% Simulation of different optical powers at different fiber lengths
  % Vars
  OSR   = Fs/Fsym;                        % oversampling ratio
  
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

    [S2, T2] = TXRX_channel(S1.', T1, Bw(i), channel); % pass through channel

    % Photodetector
    q   = 1.6e-19;                    % electron charge (C)
    R   = 1;                          % responsivity (A/W)
    Nqn = q / (2*R);                  % quantum noise (W/Hz)
    photodetector = make_photodetector('sensitivity', R, 'B_e', Bw(i));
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
clf;
hold on;
LW = 1.4;
FS = 14;

for k = 1:length(Bw)
    semilogy(L, BER(k,:), 'o-', 'LineWidth', LW);
end

xlabel('Fiber length L (km)', 'FontSize', FS);
ylabel('Bit-error rate', 'FontSize', FS);
set(gca, 'FontSize', FS, 'YScale', 'log');
grid on;

lgd = arrayfun(@(b) sprintf('B_w = %.1f GHz', b/1e9), Bw, 'UniformOutput', false);
legend(lgd, 'Location', 'southeast');

title(sprintf('OOK over fiber, P_{opt} = %.1f dBm', Popt));

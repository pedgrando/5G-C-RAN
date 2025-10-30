%% Testbench for the BER of an external modulated laser with 
%% OOK, 4-PAM and 16-PAM modulation and a fiber optic channel
%%
%% This testbench simulates the transmission of an PAM signal through an
%% external modulated laser and a photodetector. The BER is calculated
%% based on the received signal. The simulation includes a fiber optic 
%% channel with attenuation and chromatic dispersion. The simulation is 
%% used to achieve a 10Gbit/s transmission with the best BER over 100 km
%%
%% (Modulation power not representatives)
%%

clear

%% Input electrical signal
Bws  = [2.5e9 5e9 10e9];                  % electrical bandwidths (Hz)
Mods = [4 2 1];                           % Type of PAM 
Fs   = 4*max(Bws);                        % sampling frequency (Hz)
Ts   = 1/Fs;                              % sample period (s)
Nsym = 2^22;                              % number of symbols per simulation

%% Simulation of different optical powers
% Vars
Att  = 0.2;                                 % channel attenuation (dB/km)
L    = 100;                                 % fiber length (km)
Popt = L*Att + (-17:0.4:-5);                % laser power (dBm)
BER  = zeros(length(Mods), length(Popt));   % bit error rate

% Simulation
for i = 1:length(Bws)
    
    % Signal generation
    Fsym   = Bws(i);                    % symbol rate (Hz)
    Tsym   = 1/Fsym;                    % symbol period (s)
    OSR    = Fs/Fsym;                   % oversampling ratio
    M      = 2^Mods(i);                 % constellation size
    sym_tx = randi([0 M-1], Nsym, 1);   % random symbol stream
    amp_tx = sym_tx/(M-1);              % normalized amplitudes

    for j = 1:length(Popt)
         
      % Laser
      mod  = 'I';                        % modulation format
      laser = make_emlaser('P_opt_dBm', Popt(j), 'modulation', mod);
      [S1,T1,power1] = TX_optical_eml(amp_tx, Tsym, laser);
        
      S1 = repelem(S1, OSR);             % resample to Fs
      T1 = Tsym / OSR;                   % sample period (s)
   
      % Fiber optic channel
      Att = 0.2;                          % attenuation (dB/km)
      channel = make_channel('Att', Att, 'L', L); 
        
      [S2, T2] = TXRX_channel(S1.', T1, Bws(i), channel); % pass through channel
        
      % Photodetector
      q   = 1.6e-19;                    % electron charge (C)
      R   = 1;                          % responsivity (A/W)
      Nqn = q / (2*R);                  % quantum noise (W/Hz)
      photodetector = make_photodetector('sensitivity', R, 'B_e', Bws(i));
      [Sout,Tout,power2,SNRout] = RX_photodetector(S2, T2, Nqn, photodetector);
        
      % Symbols to bits conversion
      Smat     = reshape(Sout, OSR, Nsym);        % reshape to symbols
      y        = mean(Smat, 1).';                 % average over samples
      I_mean   = accumarray(sym_tx+1, y, [M 1], @mean); % mean levels 
      y_power  = (y - I_mean(1)) ./ (I_mean(end) - I_mean(1)); % normalized power
      a_hat    = sqrt( max(y_power, 0) );
      sym_rx   = round( a_hat * (M-1) );
      sym_rx   = min( max(sym_rx, 0), M-1 );
      
      bits_tx = de2bi(sym_tx,Mods(i),'left-msb').'; 
      bits_rx = de2bi(sym_rx,Mods(i),'left-msb').';
      bits_tx = bits_tx(:);                 
      bits_rx = bits_rx(:);

      % Calculate BER
      BER(i,j) = sum(bits_tx ~= bits_rx) / numel(bits_tx); 

      % Display power
      display(sprintf('Popt = %.1f dBm, Bw = %.1f GHz, BER = %.2e, Dissipation = %.2f W', ...
                      Popt(j), Bws(i)/1e9, BER(i,j), power1 + power2*1e-3));
    
    end

end

%% Plot
clf
hold on
LW = 1.4;
FS = 14;

for i = 1:length(Mods)                      % one curve per modulation
    semilogy(Popt, BER(i,:), '-o', 'LineWidth', LW);
end

xlabel('Launch optical power  P_{opt}  (dBm)', 'FontSize', FS);
ylabel('Bit-error rate', 'FontSize', FS);
set(gca, 'FontSize', FS, 'YScale', 'log');
grid on

leg_txt = arrayfun(@(k) sprintf('%d-PAM', 2^k), Mods, 'UniformOutput', false);
leg_txt{end} = 'OOK';                      
legend(leg_txt, 'Location', 'southwest');

title('BER over 100 km fiber — R_b = 10 Gb/s');

%% Testbench for the channel response
%%
%% This simulation tests and time and spectral response of a gaussian optical pulse signal
%% after passing through the channel with attenuation and chromatic dispersion.
%%

clear

%% Simulation parameters
Att = 0.2;       % Attenuation of the signal (dB/km)
L   = 100;    % Channel length (km)

%% Input electrical signal
Bw  = 10e9;                          % electrical bandwidth (Hz)
Fs  = 4*Bw;                          % sampling frequency (Hz)
T1  = 1/Fs;                          % sample period (s)

% Gaussian pulse
Ns  = 2^14;                               % number of samples
A   = 1;                                  % pulse amplitude (a.u.)
t   = -T1*100:T1:T1*100;                  % time vector (s)
sig = 2*sqrt(2*log(2))/(2*pi*(0.25*Bw));  % pulse variance (s)
S1  = A*exp(-(t.^2)/(2*sig.^2));          % input signal

%% Channel
% Vars

% Params
channel = make_channel();
channel.Att = Att;             % fiber attenuation (dB/km)
channel.L   = L;          % fiber length (km)
channel.B2 = 0;
channel.B3 = 0;

% Simulation
[S2,T2] = TXRX_channel(S1,T1,Bw,channel);

%% Performance estimation
if (channel.Att == 0 && (channel.B2 ~= 0 || channel.B3 ~= 0))

    sigma0  = sig;                        % initial rms width (s)
    Lm      = channel.L * 1e3;            % fibre length (m)
    beta2   = channel.B2 * 1e-24 * 1e-3;  % (s^2/km) -> (s^2/m)
    beta3   = channel.B3 * 1e-36 * 1e-3;  % (s^3/km) -> (s^3/m)

    % Analytical broadened rms width
    sigmaL = sqrt(sigma0.^2 + (beta2*Lm).^2 ./ (2*sigma0.^2) + 3*(beta3*Lm).^2 ./ (16*sigma0.^4));

    % Convert to FWHM (Full Width at Half Maximum)
    FWHM0   = 2*sqrt(2*log(2))*sigma0;     % initial FWHM (s)
    FWHML   = 2*sqrt(2*log(2))*sigmaL;     % expected FWHM after fibre (s)

    amp     = abs(S2);
    halfmax = max(amp)/2;
    idx     = find(amp >= halfmax);
    if ~isempty(idx)
        FWHM_sim = (idx(end)-idx(1))*T2;  % (s)
    else
        FWHM_sim = NaN;
    end

    fprintf('Analytical FWHM            : %.3f ps\n', FWHML*1e12);
    fprintf('Simulated FWHM             : %.3f ps\n', FWHM_sim*1e12);
    fprintf('Broadening factor          : %.3f×\n', FWHML/FWHM0);

elseif (channel.Att ~= 0 && (channel.B2 == 0 || channel.B3 == 0))
    fprintf('Expected attenuation (dB): %.2f dB\n', channel.Att * channel.L);
    fprintf('Simulated attenuation (dB): %.2f dB\n', 20*log10(max(S1)/max(S2)));
end


%% Plot
clf                         
hold on
LW   = 1.4;                 
FS   = 14;                  

% Time domain plot 
t1   = (0:length(S1)-1).' * T1 * 1e9;      % (ns)
t2   = (0:length(S2)-1).' * T2 * 1e9;      % (ns)

subplot(2,1,1)
plot(t1, abs(S1), 'b', ...                       % optical field before channel
     t2, abs(S2), 'r', ...                       % optical field after channel
     'LineWidth', LW)
xlabel('Time (ns)'),  ylabel('Amplitude (a.u.)')
title('Temporal response'), grid on
legend('Before fiber','After fiber'), xlim([min(t1)+2 max(t1)-2])
%legend('Before fiber','After fiber','Photodiode output')
set(gca,'FontSize',FS)

% Frequency domain plot 
Nfft = 2^nextpow2(max([numel(S1) numel(S2)]));
f    = (-Nfft/2:Nfft/2-1).'/(Nfft*T1)/1e9;    % (GHz) 
idx  = f >= 0;

spec1 = 20*log10( abs( fftshift( fft(S1 ,Nfft) ) ) / max(abs(S1)) );
spec2 = 20*log10( abs( fftshift( fft(S2 ,Nfft) ) ) / max(abs(S2)) );

subplot(2,1,2)
plot(f(idx), spec1(idx) , 'b',   ...
     f(idx), spec2(idx) , 'r',   ...
     'LineWidth', LW)
xlabel('Frequency (GHz)'), ylabel('Magnitude (dB)')
title('Spectral response'), grid on, xlim([0 Fs/2]/1e9)
legend('Before fiber','After fiber')
set(gca,'FontSize',FS)

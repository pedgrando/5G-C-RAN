isOctave = exist('OCTAVE_VERSION', 'builtin') ~= 0;


% Simulation parameters
continuousTimeSamplingRate = 19.98e9; % Operating Frequency to emulate the behavior of a continuous time system
Ts_Cont                    = 1/continuousTimeSamplingRate; % Continuous time sampling period
N                          = 2^13;     % Number of signal points (@baseband rate)

% System properties
BW  = 10e6;     % Signal bandwidth (UNILATERAL)
K   = 1.38e-23; % Boltzmann Constant
T   = 290;      % room temperature
Rin = 50;       % Matching impedance chosen equal to 50

% RF channel
sim_case = 'close' ; % 'close' or 'far'
switch sim_case
    case 'close'
        DISTANCE = 1.4; % (m)
    case 'far'
        DISTANCE = 1.4e3; % (m)
end
Fc                    = 2.4e9; % Carrier frequency
lambda                = 3e8/Fc;
channel_attenuation   = (lambda/(4*pi*DISTANCE))^2; % power gain
disp(['Channel attenuation: ' num2str(10*log10(channel_attenuation)) ' (dB;power gain)'])

% ADC Specifications
% Nbits_ADC               = 18; % to be further changed
Vref_ADC                = 1;
Fs_ADC                  = 30e6;
basebandSamplingRate    = Fs_ADC;
Ts_BB                   = 1/Fs_ADC; % Baseband sampling period

% Filter Specifications
Filt_NF    = 0;      % Ideal noiseles filter
Filt_Fcut  = BW; %  this value is not rigorously proper but should be ok for the simulation
% Filt_Order = 6;      % Filter order ; to be changed


% Simulation subproperties
Subsamp_fadc = round(continuousTimeSamplingRate/basebandSamplingRate);
t_Cont       = (0:(N*Subsamp_fadc-1))*Ts_Cont; % Time vector (@continuous time rate)
t_BB         = (0:(N-1))*Ts_BB;                % Time vector (@baseband rate)

% SNR parameters
sig_bin_width = 2;
band_lims = [0 BW];
band_lims_bin = round((band_lims/continuousTimeSamplingRate)*(N*Subsamp_fadc))+1;



%%% Modulated signal
basebandOverSampling = basebandSamplingRate/(2*BW);
NSamples_BB          = 1e3;   % Signal length (after RRC filter)
modSize              = 16; % Modulation order for 16QAM
nQAMSymbols          = round(NSamples_BB/basebandOverSampling); % Number of QAM symbols to be generated
inSig                = randi([0 modSize-1],nQAMSymbols,1);      % generate symbols as integer
% Perform modulation : convert integer symbols to complex symbols
if isOctave
   qamSig        = qammod(inSig,modSize);
   qamSig        = qamSig/sqrt(mean(abs(qamSig).^2));
else % Matlab
   qamSig        = qammod(inSig,modSize,'UnitAveragePower',true);
end

% Apply filter with upsampling to basebandSamplingRate 
basebandSig   = resample(qamSig,basebandSamplingRate,2*BW);
% Resample (compared to upfirdn) generates a signal that is exactly the 
% length we can predict without having to compensate for the delay introduced by the filter
% https://groups.google.com/d/msg/comp.soft-sys.matlab/UGLNR9vFqhM/c56ZlfUlhhcJ
basebandSig   = basebandSig/sqrt(var(basebandSig));


% fake ideal filter
F_pass = BW;
F_stop = basebandSamplingRate/2;
A_pass = 0.1; A_stop = 40;
devs = [A_pass 10^(-A_stop/20)];
[n,Wn,beta,ftype] = kaiserord([F_pass F_stop],[1 0],[devs],continuousTimeSamplingRate);
% n must be even so that the transient delay is integer
if mod(n,2) ~= 0; n = n+1;end
fake_ideal_ct_lowpass = fir1(n,Wn,ftype,kaiser(n+1,beta),'noscale');
% Normalize filter to unit Vrms
fake_ideal_ct_lowpass = fake_ideal_ct_lowpass/sqrt(var(fake_ideal_ct_lowpass));

% [gd,w] = grpdelay(fake_ideal_ct_lowpass,1,1e4);

% Ideal DAC (noiseless+fake ideal filter)
comb_dac = zeros(length(basebandSig)*Subsamp_fadc,1);
comb_dac(1:Subsamp_fadc:end) = basebandSig;
% Use fftfilt for speed and stability (instead of filter or filtfilt)
% causes a delay of (length(fake_ideal_ct_lowpass)-1)/2
zeros_post_padding = zeros(fix((length(fake_ideal_ct_lowpass)-1)/2)+1,1);
ideal_dac_output = fftfilt(fake_ideal_ct_lowpass,[comb_dac;zeros_post_padding]);
% Remove transients
ideal_dac_output_clean = ideal_dac_output((length(fake_ideal_ct_lowpass)-1)/2+(1:length(comb_dac)));
ideal_dac_output_clean = ideal_dac_output_clean/sqrt(var(ideal_dac_output_clean));
% plot(abs([basebandSig ideal_dac_output_clean(1:Subsamp_fadc:end)]))
% 10*log10(var(basebandSig)/var(basebandSig-ideal_dac_output_clean(1:Subsamp_fadc:end)))
% -> 42dB !!! SNR between interpolated signal and ground truth baseband is quite low...
% to fix this, we regenerate the baseband signal from the interpolated signal
basebandSig = ideal_dac_output_clean(1:Subsamp_fadc:end);

% RX Signal Specifications
Ptx_dBm   = 20; %dBm
rx_Vrms   = watt2Vrms(dBm2watt(Ptx_dBm)*channel_attenuation,Rin);

% Scale IQ power to rx_Vrms (20dBm-channel_attenuation)
rx_noiseless_ant_basebandSig = rx_Vrms*ideal_dac_output_clean;

% Check values before noise addition
rx_noiseless_ant_rms = sqrt(var(rx_noiseless_ant_basebandSig));
rx_noiseless_ant_pow = rx_noiseless_ant_rms^2/Rin;
rx_noiseless_ant_dBm = watt2dBm(rx_noiseless_ant_pow);
disp(['Signal power at RX antenna: ' num2str(rx_noiseless_ant_dBm) ' dBm'])
% Signal power at RX antenna: -23 dBm for close case
% Signal power at RX antenna: -83 dBm for far case

% Add complex noise (scale noise adequately)
rx_AntennaNoise_r = randn(size(rx_noiseless_ant_basebandSig))*sqrt(K*T*continuousTimeSamplingRate/2*Rin);
rx_Input          = rx_noiseless_ant_basebandSig + rx_AntennaNoise_r/sqrt(2);
rx_AntennaNoise_i = randn(size(rx_noiseless_ant_basebandSig))*sqrt(K*T*continuousTimeSamplingRate/2*Rin);
rx_Input          = rx_Input + 1i*rx_AntennaNoise_i/sqrt(2);
added_noise       = rx_AntennaNoise_r/sqrt(2) + 1i*rx_AntennaNoise_i/sqrt(2);

% 10*log10(var(rx_noiseless_ant_basebandSig)/(var(added_noise)/(continuousTimeSamplingRate/2/BW)))
% -> 81dB for close case
% -> 21dB for far case
% 10*log10(var(rx_noiseless_ant_basebandSig(1:Subsamp_fadc:end))/(var(added_noise(1:Subsamp_fadc:end))/(continuousTimeSamplingRate/2/BW)))
% -> 81dB for close case
% -> 21dB for far case



% Check values
rx_Input_rms = sqrt(var(rx_Input));
rx_Input_pow = rx_Input_rms^2/Rin;
rx_Input_dBm = watt2dBm(rx_Input_pow);
disp(['Input power at RX antenna: ' num2str(rx_Input_dBm) ' dBm'])
% Input power at RX antenna: -23 dBm for close case
% Input power at RX antenna: -73.5 dBm for far case, here the noise is significant enough to make the avg pow > signal pow.

% Check SNR with time domain computation
rx_ant_error_baseband_normalised = basebandSig/sqrt(var(basebandSig))...
    -rx_Input(1:Subsamp_fadc:end)/rx_Vrms;
rx_ant_error_baseband_normalised_pow = var(rx_ant_error_baseband_normalised);
rx_ant_sig_normalised_pow = var(basebandSig/sqrt(var(basebandSig)));
SNR_time_domain = 10*log10(rx_ant_sig_normalised_pow/(rx_ant_error_baseband_normalised_pow/(continuousTimeSamplingRate/2/BW)));
% -> SNR_time_domain == 81dB for close case
% -> SNR_time_domain == 21dB for far case
% This is SNR at LNA input 



% Gain computation: 
Prx_dBm = -23; %(dBm) highest received power level
equivalent_rms_voltage          = watt2Vrms(dBm2watt(Prx_dBm),Rin);
equivalent_peak_voltage_sine    = equivalent_rms_voltage*sqrt(2);
voltage_gain                    = Vref_ADC/equivalent_peak_voltage_sine;
power_gain_dB                   = 10*log10(voltage_gain^2);
% -> power_gain_dB == 33dB
disp(['The calculated power gain to fit the received signal to the ADC Full scale is : ' num2str(power_gain_dB) ' dB'])

RX_gain_dB = 33; %dB --> no margin for ADC saturation here !
disp(['The chosen RX gain is set to : ' num2str(RX_gain_dB) ' dB'])

% Ideal LNA
LNA_output = rx_Input(:)*10^(RX_gain_dB/20);













%%% IQ separation for real baseband signals %%%
rx_iq_split = LNA_output(:)*sqrt(2); % sqrt(2) is the factor to be applied to the signal to compensate for the 3dB loss of the IQ separation
[I_rx,Q_rx] = complx2cart(rx_iq_split);
I_rx_rms = sqrt(var(I_rx));
I_rx_pow = I_rx_rms^2/Rin;
I_rx_dBm = watt2dBm(I_rx_pow);
disp(['Signal power at IQ path: ' num2str(I_rx_dBm) ' dBm'])
% Signal power at IQ path: 10 dBm for close case
% Signal power at IQ path: -40.5 dBm for far case














%%% Perform nested loop with filter order and ADC resolution
% Number of bits of the ADC
Nbits_min = 9;
Nbits_max = 16;
Nbits_ADC_vec = Nbits_min:Nbits_max;

% Filter order
Ford_min = 3;
Ford_max = 10;
Filt_Order_vec = Ford_min:Ford_max;

% Preallocation
SNR_dB = zeros(length(Nbits_ADC_vec),length(Filt_Order_vec));

% SNR parameters
sig_bin_width = 2;
band_lims = [0 BW];
band_lims_bin = round((band_lims/Fs_ADC)*(N))+1;

% Nested loops : loop over filter order first
delay_ADC = 0;
for i = 1:length(Filt_Order_vec)
    Filt_Order = Filt_Order_vec(i);
    [Filt_z,Filt_p,Filt_k]    = butter(Filt_Order,Filt_Fcut/(continuousTimeSamplingRate/2));
    Filt_sos                  = zp2sos(Filt_z,Filt_p,Filt_k);
    filtOutput_I              = sosfilt(Filt_sos,I_rx);
    filtOutput_Q              = sosfilt(Filt_sos,Q_rx);

    [gd,w] = grpdelay(Filt_sos,0:BW/100:BW,continuousTimeSamplingRate);
    % figure;plot(w,gd)
    delay_ADC = round(mean(gd));

    % Loop over ADC resolution
    for j = 1:length(Nbits_ADC_vec)
        Nbits_ADC = Nbits_ADC_vec(j);
        % ADC
        adcOutput_I = ADC(filtOutput_I,Nbits_ADC,Vref_ADC,Fs_ADC,delay_ADC,continuousTimeSamplingRate);
        adcOutput_Q = ADC(filtOutput_Q,Nbits_ADC,Vref_ADC,Fs_ADC,delay_ADC,continuousTimeSamplingRate);
        % simple_plot_spectrum(adcOutput_I+1i*adcOutput_Q,Fs_ADC)
        % title(['Nbits_ADC ='  num2str(Nbits_ADC) ' ; Filt. ord. ='  num2str(Filt_Order)])

        adcComplex = (adcOutput_I+1i*adcOutput_Q);

        % UNFINISHED : Needs further alignment of the signal (in particular in power); 
        % and finally, the SNR computation. However, the butter filtering is a pain because of the variable delay
        % So as a conclusion, for the modulated case, it would be much more accurate and simple to use FIR filters

        % SNR computation
        % SNR_dB(j,i) = perf_estim(adcOutput,Bin_in+1,sig_bin_width,band_lims_bin);
        adcVar(j,i) = var(adcComplex);
    end
end



%%%%%%%%%%%%%%%%% Plot section %%%%%%%%%%%%%%%%%
% Prepare legend entries
legend_entries_filt_ord = [ repmat('Filt. ord. =',length(Filt_Order_vec),1) num2str(Filt_Order_vec')];
legend_entries_ADC_bits = [ repmat('ADC bits =',length(Nbits_ADC_vec),1) num2str(Nbits_ADC_vec')];


figure
subplot(1,2,1)
plot(Nbits_ADC_vec,SNR_dB,'s-')
set(gca, 'XTick', Nbits_ADC_vec);
xlabel('Number of bits of the ADC')
ylabel('SNR [dB]')
legend(cellstr(legend_entries_filt_ord),'location','southeast')

subplot(1,2,2)
plot(Filt_Order_vec,SNR_dB','s-')
set(gca, 'XTick', Filt_Order_vec);
xlabel('Filter order')
ylabel('SNR [dB]')
legend(cellstr(legend_entries_ADC_bits),'location','northwest')



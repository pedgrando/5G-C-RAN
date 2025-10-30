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
sim_case = 'far' ; % 'close' or 'far'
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
% Nbits_ADC               = 18;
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

% RX Signal Specifications
Ptx_dBm   = 20; %dBm
Vrms      = watt2Vrms(dBm2watt(Ptx_dBm)*channel_attenuation,Rin);

% Scale IQ power to Vrms (20dBm)
basebandSig = Vrms*basebandSig/sqrt(var(basebandSig));

% Check values
RX_rms = sqrt(var(basebandSig));
RX_pow = RX_rms^2/Rin;
RX_dBm = watt2dBm(RX_pow);
disp(['Signal power at RX antenna: ' num2str(RX_dBm) ' dBm'])


%%% IQ separation for real baseband signals %%%
[I_rx,Q_rx] = complx2cart(basebandSig(:));
I_rx_rms = sqrt(var(I_rx));
I_rx_pow = I_rx_rms^2/Rin;
I_rx_dBm = watt2dBm(I_rx_pow);
disp(['Signal power at RX antenna: ' num2str(I_rx_dBm) ' dBm'])


% I_rx_dBm = RX_dBm - 3dB !

% Il faut peut etre aligner I et Q à 20dBm au lieu de basebandSig

% suite à traiter


















% SNR at LNA input (unilateral computation ; reduce by 3dB for bilateral noise integration)
SNR_LNA_input = perf_estim(Input,Bin_in+1,sig_bin_width,band_lims_bin);
% -> SNR_LNA_input == 80.9 for close case
% -> SNR_LNA_input == 21 for far case

% theoretical check
theoretical_noise_pow_unilateral = -173.8 + 10*log10(BW); %dBm
theoretical_SNR = Input_dBm - theoretical_noise_pow_unilateral;
% -> theoretical_SNR == 80.8 for close case
% -> theoretical_SNR == 39.8 for far case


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
LNA_output = Input(:)*10^(RX_gain_dB/20);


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
    filtOutput                = sosfilt(Filt_sos,LNA_output);

    % Loop over ADC resolution
    for j = 1:length(Nbits_ADC_vec)
        Nbits_ADC = Nbits_ADC_vec(j);
        % ADC
        adcOutput = ADC(filtOutput,Nbits_ADC,Vref_ADC,Fs_ADC,delay_ADC,continuousTimeSamplingRate);
        % simple_plot_spectrum(adcOutput,Fs_ADC)
        % title(['Nbits_ADC ='  num2str(Nbits_ADC) ' ; Filt. ord. ='  num2str(Filt_Order)])

        % SNR computation
        SNR_dB(j,i) = perf_estim(adcOutput,Bin_in+1,sig_bin_width,band_lims_bin);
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



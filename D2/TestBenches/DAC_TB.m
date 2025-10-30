% This script demonstrates the use of the DAC function
% - with a random colored noise input signal (set to full scale)
% - in both cases : ZOH and "impulse" mode

% Rev: March 2023, Germain

close all;
clear;

addpath(genpath('./subblocks/'))
isOctave = exist('OCTAVE_VERSION', 'builtin') ~= 0;

% Simulation parameters
N                          = 2^13;     % Number of signal points (@baseband rate)

% System properties
BW  = 10e6;     % Signal bandwidth (UNILATERAL)
K   = 1.38e-23; % Boltzmann Constant
T   = 290;      % room temperature
Rin = 50;       % Matching impedance chosen equal to 50

% DAC Specifications
Nbits_DAC               = 10;
Vref_DAC                = 1;
Fs_DAC                  = 30e6;
basebandSamplingRate    = Fs_DAC;
Ts_BB                   = 1/Fs_DAC; % Baseband sampling period

continuousTimeSamplingRate = Fs_DAC*round(19.98e9/Fs_DAC); % Operating Frequency to emulate the behavior of a continuous time system
Ts_Cont                    = 1/continuousTimeSamplingRate; % Continuous time sampling period

% Simulation subproperties
Subsamp_fdac = round(continuousTimeSamplingRate/basebandSamplingRate);
N_Cont       = N*Subsamp_fdac;
t_Cont       = (0:(N_Cont-1))*Ts_Cont; % Time vector (@continuous time rate)
t_BB         = (0:(N-1))*Ts_BB;                % Time vector (@baseband rate)

%%%% Input  Generation %%%%
fin_or          = 1.1e6; % Input sine frequency
Bin_in          = round(fin_or/continuousTimeSamplingRate*N_Cont); % Determining the input bin
fin             = Bin_in*continuousTimeSamplingRate/N_Cont;
Input           = exp(1j*2*pi*fin*t_BB); % Input signal;


%%%%%%%%%%%%% Zero Order Hold %%%%%%%%%%%%%%%%%%%
mode              = 'zoh';
AnalogOutputZOH   = DAC(Input',Nbits_DAC,Vref_DAC,mode,Fs_DAC,continuousTimeSamplingRate);

%%%%%%%%%%%%% Zero Padding %%%%%%%%%%%%%%%%%%%
mode              = 'impulse';
AnalogOutputZP    = DAC(Input',Nbits_DAC,Vref_DAC,mode,Fs_DAC,continuousTimeSamplingRate);

%%%%%%%%%%%%% Power Consumption %%%%%%%%%%%%%%%%%%%
P_DAC = (2^Nbits_DAC) * basebandSamplingRate * 1e-13;
disp(['The power consumption in the DAC is ',num2str(P_DAC*1e3),' mW'])

%%%%%%%%%%%%% Plotting %%%%%%%%%%%%%%%%%%%
% Some custom parameters for the home made plot_spectrum function
window_plot_number = 1;
lineSpec_index     = 1;

figure(1)
subplot(2,2,1)
plot_spectrum(Input,window_plot_number, Fs_DAC,lineSpec_index);
xlabel('frequency (Hz)')
ylabel('PSD (dB/bin)')
title('Input Signal')
axis([0,100e6,-200,1])

subplot(2,2,2)
plot_spectrum(AnalogOutputZOH,window_plot_number,continuousTimeSamplingRate,lineSpec_index+1);  
xlabel('frequency (Hz)')
ylabel('PSD (dB/bin)')
title('DAC Output Zero Holder')
axis([0,100e6,-200,1])

subplot(2,2,3)
plot_spectrum(AnalogOutputZP,window_plot_number,continuousTimeSamplingRate,lineSpec_index+2);
xlabel('frequency (Hz)')
ylabel('PSD (dB/bin)')
title('DAC Output  Zero Padding')
axis([0,100e6,-200,1])

subplot(2,2,4)
plot_spectrum(AnalogOutputZP*(continuousTimeSamplingRate/Fs_DAC),window_plot_number,continuousTimeSamplingRate,lineSpec_index+2); 
hold on
plot_spectrum(AnalogOutputZOH,window_plot_number,continuousTimeSamplingRate,lineSpec_index+1);
plot_spectrum(Input,window_plot_number, Fs_DAC,lineSpec_index);
xlabel('frequency (Hz)')
ylabel('PSD (dB/bin)')
title('All signals (normalized)')
axis([0,100e6,-200,20])





%%%%%%%%%%%%%%%%% ACPR section %%%%%%%%%%%%%%%%%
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

% Scale to fit real and imag to DAC dynamics
basebandSig = basebandSig/max(max(abs(complx2cart(basebandSig(:)))));


%%% IQ separation for real baseband signals %%%
[I_norm,Q_norm] = complx2cart(basebandSig(:));


% Number of bits of the DAC
Nbits_min = 6;
Nbits_max = 18;
Nbits_DAC_vec = Nbits_min:Nbits_max;

% Preallocation
SNR_dB = zeros(length(Nbits_DAC_vec),1);

% SNR parameters
sig_bin_width = 2;
band_lims = [0 BW];
band_lims_bin = round((band_lims/continuousTimeSamplingRate)*(N*Subsamp_fdac))+1;

% Nested loops
for i=1:length(Nbits_DAC_vec)

    % DAC
    Nbits_DAC     = Nbits_DAC_vec(i);
    dacOutput_I   = DAC(I_norm,Nbits_DAC,Vref_DAC,mode,Fs_DAC,continuousTimeSamplingRate);
    dacOutput_Q   = DAC(Q_norm,Nbits_DAC,Vref_DAC,mode,Fs_DAC,continuousTimeSamplingRate);

    Vrms_dac_out = sqrt(mean(abs(dacOutput_I).^2));
    Pavg_dac_out = Vrms_dac_out^2/Rin;
    %disp([num2str(10*log10(Pavg_filt_out/1e-3)) ' dBm'])
        
    % ACPR
    ACPR_dB(i) = compute_ACPR_lowpass_realval(dacOutput_I+1i*dacOutput_Q,[0 BW],2*BW+BW*0.8*[-1 1],continuousTimeSamplingRate);

    %disp(' ')
end

%%%%%%%%%%%%%%%%% Plot section %%%%%%%%%%%%%%%%%
% Prepare legend entries
legend_entries_DAC_bits = [ repmat('DAC bits =',length(Nbits_DAC_vec),1) num2str(Nbits_DAC_vec')];

figure
plot(Nbits_DAC_vec,ACPR_dB,'s-')
set(gca, 'XTick', Nbits_DAC_vec);
xlabel('Number of bits of the DAC')
ylabel('ACPR [dB]')



% This script demonstrates the use of the rfPA function
% - with a thermally noised RF sinusoidal input signal

% Rev: March 2022, Chadi+Germain
% Rev: March 2023, Germain

close all;
clear;

%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
%%%                Simulation Options                   %%%
%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%
PA_type_sel      = 1;       % * no options yet *  

% Simulation parameters
continuousTimeSamplingRate = 19.98e9; % Operating Frequency to emulate the behavior of a continuous time system
Ts_Cont                    = 1/continuousTimeSamplingRate; % Continuous time sampling period
N_Cont                     = 2^18;   % Number of signal points (@continuous time rate)

% System properties
BW  = 10e6;     % Signal bandwidth
K   = 1.38e-23; % Boltzmann Constant
T   = 290;      % room temperature
Rin = 50;       % Matching impedance chosen equal to 50

% RF parameters
Flo       = 2.4e9;
BW_rf     = 2*BW;

% Simulation subproperties
t_Cont       = (0:(N_Cont-1))*Ts_Cont; % Time vector (@continuous time rate)

% Input signal
fin_or          = Flo+1.1e6; % Input sine frequency
Bin_in          = round(fin_or/continuousTimeSamplingRate*N_Cont); % Determining the input bin
fin             = Bin_in*continuousTimeSamplingRate/N_Cont;

Pin             = 0;  %Pin in dBm
Ain             = sqrt(10.^((Pin-30)/10)*2*Rin);
AntennaNoise    = randn(1,N_Cont)*sqrt(K*T*continuousTimeSamplingRate/2*Rin);
in              = Ain*sin(2*pi*fin*t_Cont+rand()*2*pi)+AntennaNoise; % Input signal

% PA parameters
PA_model    = PA_type_sel; %%% Select a model between 1, 2, 3, 4 or 5

%%% RF Amplification %%%
switch PA_model
  case 1    % ZX60-V62+ 
    PA_IIP3       = 18.04;    % PA IIP3 ; in dBm
    PA_NF         = 5.1;      % PA Noise figure ; in dB
    PA_Gain       = 13.41;    % PA Gain ; in dB power
    P_RFAMP       = 0.41;     % RF power amplifier power ; in W
    attenuation   = 0;        % (dB) simulates an attenuator in the circuit
  case 2    % ZX60-V63+
    PA_IIP3       = 10.9;     % PA IIP3 ; in dBm
    PA_NF         = 3.7;      % PA Noise figure ; in dB
    PA_Gain       = 20.3;     % PA Gain ; in dB power
    P_RFAMP       = 0.345;    % RF power amplifier power ; in W
    attenuation   = 2;        % (dB) simulates an attenuator in the circuit
  case 3    % ZHL-42 (12V)
    PA_IIP3       = 8;        % PA IIP3 ; in dBm
    PA_NF         = 7.55;     % PA Noise figure ; in dB
    PA_Gain       = 32;       % PA Gain ; in dB power
    P_RFAMP       = 13.2;     % RF power amplifier power ; in W
    attenuation   = 16.8;     % (dB) simulates an attenuator in the circuit
  case 4    % RFLUPA05M06G
    PA_IIP3       = 9;        % PA IIP3 ; in dBm
    PA_NF         = 8;        % PA Noise figure ; in dB
    PA_Gain       = 33;       % PA Gain ; in dB power
    P_RFAMP       = 3.36;     % RF power amplifier power ; in W
    attenuation   = 17.80;    % (dB) simulates an attenuator in the circuit
  case 5    % ADL5606
    PA_IIP3       = 21.2;     % PA IIP3 ; in dBm
    PA_NF         = 4.7;      % PA Noise figure ; in dB
    PA_Gain       = 24.3;     % PA Gain ; in dB power
    P_RFAMP       = 1.81;     % RF power amplifier power ; in W
    attenuation   = 9.54;     % (dB) simulates an attenuator in the circuit
  otherwise
    PA_IIP3       = 100;      % PA IIP3 ; in dBm
    PA_NF         = 5;        % PA Noise figure ; in dB
    PA_Gain       = 10;       % PA Gain ; in dB power
    P_RFAMP       = 0;        % RF power amplifier power ; in W
    attenuation   = 0;        % (dB) simulates an attenuator in the circuit   
end


% Operate PA
PA_out = rfPA(in,PA_Gain,PA_NF, PA_IIP3,Rin,continuousTimeSamplingRate/2);

%%%%% SNR estimation %%%%%
% Compute bins
Bin_low   = round((Flo-BW_rf/2)/continuousTimeSamplingRate*N_Cont); % Determining the bandwidth bins
Bin_high  = round((Flo+BW_rf/2)/continuousTimeSamplingRate*N_Cont); % Determining the bandwidth bins
win_width = 5;                                                      % window width in bins
% Compute SNR on specified bins
SNR_in    = perf_estim(in,Bin_in,win_width,[Bin_low Bin_high]);
SNR_out   = perf_estim(PA_out,Bin_in,win_width,[Bin_low Bin_high]);
% Display results
disp(['The SNR at the PA input is ',num2str(SNR_in),' dB'])
disp(['The SNR at the PA output is ',num2str(SNR_out), ' dB'])
disp(['The power consumption in the PA is ',num2str(P_RFAMP), ' W'])

%%%%%%%%%%%% Plotting %%%%%%%%%%%%
voltsq2mwatt        = 1e3/Rin; % Conversion factor from V^2 to milliWatt
window_number       = 1;
lineSpec_index      = 1;

plot_spectrum(PA_out*sqrt(voltsq2mwatt),window_number,continuousTimeSamplingRate,lineSpec_index);
hold on
plot_spectrum(in*sqrt(voltsq2mwatt),window_number,continuousTimeSamplingRate,lineSpec_index+1);
legend('output','input')
xlabel('frequency (Hz)')
ylabel('PSD (dBm/bin)')









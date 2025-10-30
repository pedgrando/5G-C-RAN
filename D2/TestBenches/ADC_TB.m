close all;
clear;

%%% Signal Generation %%%
continuousTimeSamplingRate    = 20e9;     % A sampling rate which is sufficiently high in order to be close to the continous time
basebandSamplingRate_or       = 30e6;     % The sampling rate of the complex baseband signal ; Units : Samples/second
                                          % in this project it MUST BE a multiple of symbolRate
% System properties
BW  = 15e6;     % Signal bandwidth
K   = 1.38e-23; % Boltzmann Constant
T   = 290;      % room temperature
Rin = 50;       % Matching impedance chosen equal to 50

basebandSamplingRate          = continuousTimeSamplingRate/round(continuousTimeSamplingRate/basebandSamplingRate_or);


%%% Signal Characteristics %%%
symbolRate              = 20e6;  % The raw symbol rate : the raw complex QAM symbols are sent at this rate ; Units : Symbols/second
basebandOverSampling    = round(basebandSamplingRate/symbolRate);
NSamples_BB             = 2^16;   % Signal length (after RRC filter)

% Signal frequencies
freqVin_or1   = 7.12e6;
freqVin_or2   = 6.12e6;
% Place the sine waves in an FFT bin
freqVin1      = round(freqVin_or1/basebandSamplingRate*NSamples_BB)...
                  *basebandSamplingRate/NSamples_BB;

% Time vector of the simulation
N_Cont = NSamples_BB*round(continuousTimeSamplingRate/basebandSamplingRate);
t = 0:1/continuousTimeSamplingRate:(N_Cont-1)/continuousTimeSamplingRate;


%%% Analog to Digital Conversion %%%
delay   = 0; % WARNING : non trivial value !!! to be thoroughly analyzed
adcSamplingRate = basebandSamplingRate;
Vref = 1;

AntennaNoise    = randn(1,N_Cont)*sqrt(K*T*continuousTimeSamplingRate/2*Rin);
rxSignal        = sin(2*pi*(freqVin1)*t+rand()*2*pi) + AntennaNoise ; % Input signal

% Range of bits
nBitADC = 6:18;
SQNR_out  = zeros(1,length(nBitADC));
P_ADC  = zeros(1,length(nBitADC));

%%%%% SNR estimation %%%%%
% Compute bins
Bin_in    = round(freqVin1/continuousTimeSamplingRate*N_Cont);        % Determining the input bin
Bin_low   = 1; % Determining the bandwidth bins
Bin_high  = round((freqVin1+BW)/continuousTimeSamplingRate*N_Cont); % Determining the bandwidth bins
win_width = 4;                                                       

SNR_in = perf_estim(rxSignal,Bin_in,win_width,[Bin_low Bin_high]);

Bin_out = round(freqVin1/adcSamplingRate*NSamples_BB);

for j=1:1000
    for i=1:length(nBitADC) 
      % Perform conversion
       adc_out = ADC(rxSignal(:),nBitADC(i),Vref,adcSamplingRate,delay,continuousTimeSamplingRate);
    
       SNR_out   = perf_estim(adc_out,round(freqVin1/adcSamplingRate*NSamples_BB),win_width,[Bin_low Bin_high]);                                                         
    
       SQNR_out(i) = SQNR_out(i) + SNR_out;
    
        % ADC power
       P_ADC(i) = P_ADC(i) + (2^nBitADC(i)) * basebandSamplingRate * 1e-13;
    
    end
end

SQNR_out = SQNR_out./1000;

%%% Plot Signal %%%
voltsq2mwatt        = 1e3/Rin; % Conversion factor from V^2 to milliWatt
window_number       = 1;
lineSpec_index      = 1;

hold on
plot_spectrum(adc_out*sqrt(voltsq2mwatt),window_number,adcSamplingRate,lineSpec_index);
title('Sinusoid spectrum in the ADC output')
xlabel('frequency (Hz)')
ylabel('PSD (dBm/bin)')

figure
yyaxis left
plot(nBitADC, SQNR_out, 'b--')
ylabel('Output SNR (dB)')    % Label for the left axis
ylim([min(SQNR_out) (max(SQNR_out)+10)])

yyaxis right
plot(nBitADC, P_ADC, 'r-')
ylabel('Power (mW)')       % Label for the right axis

xlabel('Number of bits')
title('ADC behavior with respect to number of bits')
legend('SNR', 'Power Consumption')
grid on

figure
plot(nBitADC, SNR_in-SQNR_out, 'b--')
ylabel('NF (dB)')    % Label for the left axis
ylim([min(SNR_in-SQNR_out) (max(SNR_in-SQNR_out)+10)])
xlabel('Number of bits')
title('ADC NF with respect to number of bits')
grid on
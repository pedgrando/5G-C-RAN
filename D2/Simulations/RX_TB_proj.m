% This script demonstrates how to compose a complete RX chain using
% - LNA
% - Mixer
% - Fake Analog filter
% - ADC
% The RF signal is a thermally noised sine wave
% 
% This is the RX_TB.m version  for TELECOM205

% Rev: March 2023, Germain
% Rev: Dec. 2023, Germain

close all;
clear;

% Simulation parameters
continuousTimeSamplingRate = 19.89e9; % Operating Frequency to emulate the behavior of a continuous time system
%N_Cont                     = 2^18;   % Number of signal points 
N                           = 2^13;       % Number of signal points (@ADC rate)
distance_sel                = 2;      % 1 -> 1400m , 2 -> 1.4m (only for 'perf' analysis)
plot_sel                    = 'perf'; % 'dist' plots a curve showing the output SNR as a function of the distance while 'perf' and default case plot the system full perf analysis

% Distances considered in this simulation
distances = [ ...
    1404.57, ...
     789.79, ...
     444.22, ...
     249.47, ...
     140.46, ...
      79.09, ...
      44.42, ...
      24.95, ...
      14.05, ...
       7.91, ...
       4.44, ...
       2.50, ...
       1.41 ];

% System properties
BW  = 15e6;     % Signal bandwidth
K   = 1.38e-23; % Boltzmann Constant
T   = 290;      % room temperature
Rin = 50;       % Matching impedance chosen equal to 50

% RF parameters
Flo       = 2.4e9;
BW_rf     = 2*BW;

% ADC parameters
Fs_ADC          = 30e6;       % Sampling frequency ADC a.k.a basebandSamplingRate
continuousTimeSamplingRate = Fs_ADC*round(continuousTimeSamplingRate/Fs_ADC);  % Updating operating frequency 
Ts_Cont         = 1/continuousTimeSamplingRate;
Vref            = 1;          % Reference voltage of the ADC
Nbits_ADC       = 13;         % Number of bits for the ADC

% Baseband amplifier parameters
BBamp_Gain    = 15; % (dB)
BBamp_IIP3    = 8; % (dBm)
BBamp_NF      = 10; % (dB) BBamp noise factor + mixer noise factor (included just to be more realistic)
BBamp_band    = 10e6;% (MHz)

% LNA
LNA_Gain = 15;   % (dB)
LNA_IIP3 = 0;    % (dBm)
LNA_NF   = 2.5;  % (dB)

%%% Baseband fake Analog filter %%%
RXBB_Filt_NF    = 0;     %(in dB)

RXBB_Filt_rp    = 0.1;         % Passband ripple in dB
RXBB_Filt_rs    = 45;          % Stopband ripple in dB
RXBB_Filt_fs    = continuousTimeSamplingRate; % Sampling frequency (Hz)
RXBB_Filt_f     = [10 15]*1e6;  % Cutoff frequencies (Hz)
RXBB_Filt_a     = [1 0];        % Desired amplitudes
% Convert the deviations to linear units. 
RXBB_Filt_dev   = [(10^(RXBB_Filt_rp/20)-1)/(10^(RXBB_Filt_rp/20)+1) 10^(-RXBB_Filt_rs/20)];
% Design the filter
[RXBB_Filt_n,RXBB_Filt_fo,RXBB_Filt_ao,RXBB_Filt_w] ...
                = firpmord(RXBB_Filt_f,RXBB_Filt_a,RXBB_Filt_dev,RXBB_Filt_fs);
disp('Designing the RX filter - This takes a while...')
RXBB_Filt       = firpm(RXBB_Filt_n,RXBB_Filt_fo,RXBB_Filt_ao,RXBB_Filt_w);

% Simulation subproperties
N_Cont = N*round(continuousTimeSamplingRate/Fs_ADC); % Number of signal points (@continuous time rate)
t_Cont = (0:(N_Cont-1))*Ts_Cont; % Time vector (@continuous time rate)
Ts_ADC = 1/Fs_ADC;                                % Sampling period ADC
t_ADC  = 0:Ts_ADC:(N-1)*Ts_ADC;                   % Time vector Simulation

% Input signal
fin_or       = 1.1e6;          % Input sine frequency
Bin_in       = round(fin_or/Fs_ADC*N); % Determining the input bin
fin          = Bin_in*Fs_ADC/N;        % 

Pin             = (-83:5:-23);  % Pin in dBm

%%% Plotting %%%
voltsq2mwatt    = 1e3/Rin; % Conversion factor from V^2 to milliWatt
window_number   = 1;
lineSpec_index  = 1;
fullband        = true;

SNR_out = zeros(length(Pin),1);

switch(plot_sel)
    case 'dist'
        for i=1:length(Pin)
            Ain             = sqrt(10.^((Pin(i)-30)/10)*2*Rin);
            AntennaNoise    = randn(1,N_Cont)*sqrt(K*T*continuousTimeSamplingRate/2*Rin);
            rxSignal        = Ain*sin(2*pi*(Flo+fin)*t_Cont+rand()*2*pi)+AntennaNoise; % Input signal

            %%%% RX section %%%%
            % Operate LNA
            rfLNASignal = rfLNA(rxSignal,LNA_Gain,LNA_NF,LNA_IIP3,Rin,continuousTimeSamplingRate/2);

            % Mixing down to BB
            [basebandAnalog_raw_I,basebandAnalog_raw_Q] = downMixer(rfLNASignal,Flo,continuousTimeSamplingRate);

            % Perform filtering
            disp('Filtering with the RX filter - This takes a while...')
            basebandAnalog_filtrx_I = basebandAnalogFiltFake(basebandAnalog_raw_I,RXBB_Filt,RXBB_Filt_NF,Rin,continuousTimeSamplingRate);
            basebandAnalog_filtrx_Q = basebandAnalogFiltFake(basebandAnalog_raw_Q,RXBB_Filt,RXBB_Filt_NF,Rin,continuousTimeSamplingRate);

            % Perform Baseband amplification
            basebandAnalog_amp_I = BBamp(basebandAnalog_filtrx_I,BBamp_Gain,BBamp_NF,BBamp_IIP3,Rin,BBamp_band,continuousTimeSamplingRate);
            basebandAnalog_amp_Q = BBamp(basebandAnalog_filtrx_Q,BBamp_Gain,BBamp_NF,BBamp_IIP3,Rin,BBamp_band,continuousTimeSamplingRate);

            % Perform AD conversion
            delay_ADC = 0; % A delay used to compensate for the delay caused by the filters
            basebandAnalog_adc_I = ADC(basebandAnalog_amp_I,Nbits_ADC,Vref,Fs_ADC,delay_ADC,continuousTimeSamplingRate);
            basebandAnalog_adc_Q = ADC(basebandAnalog_amp_Q,Nbits_ADC,Vref,Fs_ADC,delay_ADC,continuousTimeSamplingRate);

            % IQ combination for complex baseband signals
            basebandComplexDigital = complex(basebandAnalog_adc_I,basebandAnalog_adc_Q);

            %%% SNR Computations %%%

            % Compute bins with fftshifted psd (hence N/2 is the DC bin)
            Bin_limits     = N/2+[round(-BW/Fs_ADC*N)+1,round(BW/Fs_ADC*N)];
            % Compute SNR
            Bin_sig_shiftd = N/2+Bin_in;
            bin_width      = 4;
            SNR_out(i)     = perf_estim(basebandComplexDigital,Bin_sig_shiftd,bin_width,Bin_limits,fullband);

        end
        
        figure
        plot(distances,SNR_out,'s-')
        xlabel('Distance')
        ylabel('SNR at the output of the ADC [dB]')
        title('ADCs Output SNR variation with the distance')
        legend('Output SNR')

    otherwise

        if distance_sel == 1 
            Ain   = sqrt(10.^((Pin(1)-30)/10)*2*Rin);
        else
            Ain   = sqrt(10.^((Pin(end)-30)/10)*2*Rin);
        end
        
        AntennaNoise    = randn(1,N_Cont)*sqrt(K*T*continuousTimeSamplingRate/2*Rin);
        rxSignal        = Ain*sin(2*pi*(Flo+fin)*t_Cont+rand()*2*pi)+AntennaNoise; % Input signal

        %%%% RX section %%%%
        % Operate LNA
        rfLNASignal = rfLNA(rxSignal,LNA_Gain,LNA_NF,LNA_IIP3,Rin,continuousTimeSamplingRate/2);
        % LNA power
        P_LNA = (1e-2)/(10^(LNA_NF/10)-1);
        disp(['Power consumed at LNA ' num2str(P_LNA*1e3) ' mW'])

        % Mixing down to BB
        [basebandAnalog_raw_I,basebandAnalog_raw_Q] = downMixer(rfLNASignal,Flo,continuousTimeSamplingRate);
        % Down sampling mixer power
        P_DOWNSAMP = 5 * Flo * 1e-12;
        disp(['Power consumed at downmixer ' num2str(P_DOWNSAMP*1e3) ' mW'])

        % Perform filtering
        disp('Filtering with the RX filter - This takes a while...')
        basebandAnalog_filtrx_I = basebandAnalogFiltFake(basebandAnalog_raw_I,RXBB_Filt,RXBB_Filt_NF,Rin,continuousTimeSamplingRate);
        basebandAnalog_filtrx_Q = basebandAnalogFiltFake(basebandAnalog_raw_Q,RXBB_Filt,RXBB_Filt_NF,Rin,continuousTimeSamplingRate);
        
        % Perform Baseband amplification
        basebandAnalog_amp_I = BBamp(basebandAnalog_filtrx_I,BBamp_Gain,BBamp_NF,BBamp_IIP3,Rin,BBamp_band,continuousTimeSamplingRate);
        basebandAnalog_amp_Q = BBamp(basebandAnalog_filtrx_Q,BBamp_Gain,BBamp_NF,BBamp_IIP3,Rin,BBamp_band,continuousTimeSamplingRate);
        % Baseband amplifier power
        P_BBAMP = 2*BBamp_band * 1e-9;
        disp(['Power consumed at Baseband Amplifier ' num2str(P_BBAMP*1e3) ' mW'])
        
        % Perform AD conversion
        delay_ADC = 0; % A delay used to compensate for the delay caused by the filters
        basebandAnalog_adc_I = ADC(basebandAnalog_amp_I,Nbits_ADC,Vref,Fs_ADC,delay_ADC,continuousTimeSamplingRate);
        basebandAnalog_adc_Q = ADC(basebandAnalog_amp_Q,Nbits_ADC,Vref,Fs_ADC,delay_ADC,continuousTimeSamplingRate);
        % ADC power
        P_ADC = 2*(2^Nbits_ADC) * Fs_ADC * 1e-13;
        disp(['Power consumed at ADC ', num2str(P_ADC*1e3), ' mW'])
        
        % IQ combination for complex baseband signals
        basebandComplexDigital = complex(basebandAnalog_adc_I,basebandAnalog_adc_Q);
        
        P_total = P_ADC + P_BBAMP + P_DOWNSAMP + P_LNA;
        disp(['Total power consumed ' num2str(P_total*1e3) ' mW'])

        %%% Plotting %%%
        voltsq2mwatt    = 1e3/Rin; % Conversion factor from V^2 to milliWatt
        window_number   = 1;
        lineSpec_index  = 1;
        fullband        = true;
        
        
        subplot(2,2,1)
        plot_spectrum(rfLNASignal*sqrt(voltsq2mwatt),window_number,continuousTimeSamplingRate,lineSpec_index);
        title('spectrum output LNA')
        xlabel('Frequency (Hz)')
        ylabel('PSD (dBm/bin)')
        subplot(2,2,2)
        
        plot_spectrum(basebandAnalog_filtrx_I*sqrt(voltsq2mwatt),window_number,continuousTimeSamplingRate,lineSpec_index+1);
        title('spectrum filter mixer')
        xlabel('frequency(Hz)')
        ylabel('PSD(dBm/bin)')
        axis([0 100e6 -250 0])
        
        
        
        subplot(2,2,3)
        plot_spectrum(basebandAnalog_adc_I*sqrt(voltsq2mwatt),window_number,Fs_ADC,lineSpec_index+2);
        title('spectrum ADC')
        xlabel('Frequency (Hz)')
        ylabel('PSD (dBm/bin)')
        
        
        subplot(2,2,4)
        plot_spectrum(basebandComplexDigital,window_number,Fs_ADC,lineSpec_index+3,fullband);
        title('spectrum reconstructed complex output')
        xlabel('Frequency (Hz)')
        ylabel('PSD (dBm/bin)')
        
        %%% SNR Computations %%%
        
        % Compute bins with fftshifted psd (hence N/2 is the DC bin)
        Bin_limits     = N/2+[round(-BW/Fs_ADC*N)+1,round(BW/Fs_ADC*N)];
        % Compute SNR
        Bin_sig_shiftd = N/2+Bin_in;
        bin_width      = 4;
        SNR_out        = perf_estim(basebandComplexDigital,Bin_sig_shiftd,bin_width,Bin_limits,fullband);
        
        
        disp(['The SNR at the output of the ADC is ',num2str(SNR_out), ' dB'])
end






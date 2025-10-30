% This script finds an optimal configuration in terms of power consumption
% for the receiver tested for 1.4km communications
%

close all;
clear;

% Simulation parameters
type                       = 1;       % 1 - Brute-Force Optimization // 2 - Power and SNR plot
continuousTimeSamplingRate = 19.89e9; % Operating Frequency to emulate the behavior of a continuous time system
%N_Cont                     = 2^18;   % Number of signal points 
N                           = 2^13;       % Number of signal points (@ADC rate)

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
Nbits_ADCs_cell = {[15:-1:13] , [13]};
Nbits_ADCs      = Nbits_ADCs_cell{type}; % Number of bits for the ADC

% Baseband amplifier parameters
BBamp_Gain    = 15;  % (dB)
BBamp_IIP3    = 8;   % (dBm)
BBamp_NF      = 10;  % (dB) BBamp noise factor
BBamp_band    = 10e6;% (MHz)

% LNA
LNA_Gain = 15;                 % (dB)
LNA_IIP3 = 0;                  % (dBm)
LNA_NFs_cell = {[2:0.5:4], [2:1:7]}; 
LNA_NFs  = LNA_NFs_cell{type}; % (dB)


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

Pin          = -83;                    % Pin in dBm

%%% Simulating %%%
Ain   = sqrt(10.^((Pin(1)-30)/10)*2*Rin);
AntennaNoise    = randn(1,N_Cont)*sqrt(K*T*continuousTimeSamplingRate/2*Rin);
rxSignal        = Ain*sin(2*pi*(Flo+fin)*t_Cont+rand()*2*pi)+AntennaNoise; % Input signal
voltsq2mwatt    = 1e3/Rin; % Conversion factor from V^2 to milliWatt
window_number   = 1;
lineSpec_index  = 1;
fullband        = true;

%%%% RX section %%%%
data = {};
k = 1;
if type == 1
    for i = 1:length(Nbits_ADCs)
        Nbits_ADC = Nbits_ADCs(i);
        for j = 1:length(LNA_NFs)
            LNA_NF = LNA_NFs(j);
    
            % Operate LNA
            rfLNASignal = rfLNA(rxSignal,LNA_Gain,LNA_NF,LNA_IIP3,Rin,continuousTimeSamplingRate/2);
            
            % LNA power
            P_LNA = (1e-2)/(10^(LNA_NF/10)-1);
            
            % Mixing down to BB
            [basebandAnalog_raw_I,basebandAnalog_raw_Q] = downMixer(rfLNASignal,Flo,continuousTimeSamplingRate);
            
            % Down sampling mixer power
            P_DOWNSAMP = 5 * Flo * 1e-12;
            
            % Perform filtering
            fprintf('Filtering with the RX filter for NF_LNA = %.2f and Nbits = %d\n', LNA_NF, Nbits_ADC)
            basebandAnalog_filtrx_I = basebandAnalogFiltFake(basebandAnalog_raw_I,RXBB_Filt,RXBB_Filt_NF,Rin,continuousTimeSamplingRate);
            basebandAnalog_filtrx_Q = basebandAnalogFiltFake(basebandAnalog_raw_Q,RXBB_Filt,RXBB_Filt_NF,Rin,continuousTimeSamplingRate);
            
            % Perform Baseband amplification
            basebandAnalog_amp_I = BBamp(basebandAnalog_filtrx_I,BBamp_Gain,BBamp_NF,BBamp_IIP3,Rin,BBamp_band,continuousTimeSamplingRate);
            basebandAnalog_amp_Q = BBamp(basebandAnalog_filtrx_Q,BBamp_Gain,BBamp_NF,BBamp_IIP3,Rin,BBamp_band,continuousTimeSamplingRate);
            
            % Baseband amplifier power
            P_BBAMP = 2*BBamp_band * 1e-9;
            
            % Perform AD conversion
            delay_ADC = 0; % A delay used to compensate for the delay caused by the filters
            basebandAnalog_adc_I = ADC(basebandAnalog_amp_I,Nbits_ADC,Vref,Fs_ADC,delay_ADC,continuousTimeSamplingRate);
            basebandAnalog_adc_Q = ADC(basebandAnalog_amp_Q,Nbits_ADC,Vref,Fs_ADC,delay_ADC,continuousTimeSamplingRate);
            
            % ADC power
            P_ADC = 2*(2^Nbits_ADC) * Fs_ADC * 1e-13;
            
            % IQ combination for complex baseband signals
            basebandComplexDigital = complex(basebandAnalog_adc_I,basebandAnalog_adc_Q);
            
            %%% Power Computation %%%
            P_total = P_ADC + P_BBAMP + P_DOWNSAMP + P_LNA;        
    
            %%% SNR Computations %%%
            % Compute bins with fftshifted psd (hence N/2 is the DC bin)
            Bin_limits     = N/2+[round(-BW/Fs_ADC*N)+1,round(BW/Fs_ADC*N)];
            % Compute SNR
            Bin_sig_shiftd = N/2+Bin_in;
            bin_width      = 4;
            SNR_out        = perf_estim(basebandComplexDigital,Bin_sig_shiftd,bin_width,Bin_limits,fullband);
            
            % Save new data if it works
            if SNR_out >= 10
                data{k} = {LNA_NF, Nbits_ADC, P_total};
                k = k + 1;
            else
                break;
            end
        end
    end
    
    %%% Output optimized values %%%
    power_values = cellfun(@(d) d{3}, data);
    [~, minIndex] = min(power_values);
    tmp = data{minIndex};
    NF    = tmp{1};
    Bits  = tmp{2};
    Power = tmp{3};
    
    fprintf('The most optimized configuration found is:\n')
    fprintf('Noise Figure of the LNA: NF = %.2f\n', NF)
    fprintf('Number of bits of each ADC: Nbits = %d\n', Bits)
    fprintf('Power Consumption: P = %.2f\n', Power*1e3)
    
    
    %%% First benchmark intervals and results %%%
    % N_bits range -> [13:1:15]
    % NF_LNA range -> [2:0.5:4]
    
    % Results: [N_bits, NF_LNA, Power] = []

elseif type == 2

    Nbits_ADC = Nbits_ADCs(1);
    for j = 1:length(LNA_NFs)
        LNA_NF = LNA_NFs(j);

        % Operate LNA
        rfLNASignal = rfLNA(rxSignal,LNA_Gain,LNA_NF,LNA_IIP3,Rin,continuousTimeSamplingRate/2);
        
        % LNA power
        P_LNA = (1e-2)/(10^(LNA_NF/10)-1);
        
        % Mixing down to BB
        [basebandAnalog_raw_I,basebandAnalog_raw_Q] = downMixer(rfLNASignal,Flo,continuousTimeSamplingRate);
        
        % Down sampling mixer power
        P_DOWNSAMP = 5 * Flo * 1e-12;
        
        % Perform filtering
        fprintf('Filtering with the RX filter for NF_LNA = %.2f and Nbits = %d\n', LNA_NF, Nbits_ADC)
        basebandAnalog_filtrx_I = basebandAnalogFiltFake(basebandAnalog_raw_I,RXBB_Filt,RXBB_Filt_NF,Rin,continuousTimeSamplingRate);
        basebandAnalog_filtrx_Q = basebandAnalogFiltFake(basebandAnalog_raw_Q,RXBB_Filt,RXBB_Filt_NF,Rin,continuousTimeSamplingRate);
        
        % Perform Baseband amplification
        basebandAnalog_amp_I = BBamp(basebandAnalog_filtrx_I,BBamp_Gain,BBamp_NF,BBamp_IIP3,Rin,BBamp_band,continuousTimeSamplingRate);
        basebandAnalog_amp_Q = BBamp(basebandAnalog_filtrx_Q,BBamp_Gain,BBamp_NF,BBamp_IIP3,Rin,BBamp_band,continuousTimeSamplingRate);
        
        % Baseband amplifier power
        P_BBAMP = 2*BBamp_band * 1e-9;
        
        % Perform AD conversion
        delay_ADC = 0; % A delay used to compensate for the delay caused by the filters
        basebandAnalog_adc_I = ADC(basebandAnalog_amp_I,Nbits_ADC,Vref,Fs_ADC,delay_ADC,continuousTimeSamplingRate);
        basebandAnalog_adc_Q = ADC(basebandAnalog_amp_Q,Nbits_ADC,Vref,Fs_ADC,delay_ADC,continuousTimeSamplingRate);
        
        % ADC power
        P_ADC = 2*(2^Nbits_ADC) * Fs_ADC * 1e-13;
        
        % IQ combination for complex baseband signals
        basebandComplexDigital = complex(basebandAnalog_adc_I,basebandAnalog_adc_Q);
        
        %%% Power Computation %%%
        P_total = P_ADC + P_BBAMP + P_DOWNSAMP + P_LNA;        

        %%% SNR Computations %%%
        % Compute bins with fftshifted psd (hence N/2 is the DC bin)
        Bin_limits     = N/2+[round(-BW/Fs_ADC*N)+1,round(BW/Fs_ADC*N)];
        % Compute SNR
        Bin_sig_shiftd = N/2+Bin_in;
        bin_width      = 4;
        SNR_out        = perf_estim(basebandComplexDigital,Bin_sig_shiftd,bin_width,Bin_limits,fullband);
        
        % Save new data
        data{k} = {LNA_NF, SNR_out, P_total};
        k = k + 1;
    end
    
    %%% Output optimized values %%%
    LNA_NF_values = cellfun(@(d) d{1}, data);
    SNR_values = cellfun(@(d) d{2}, data);
    power_values = cellfun(@(d) d{3}, data);
    power_values = power_values * 1e3;

    hold on
    yyaxis left
    plot(LNA_NF_values, SNR_values, 'b--')
    ylabel('Output SNR (dB)')    % Label for the left axis
    ylim([min(SNR_values) (max(SNR_values)+10)])
    
    yyaxis right
    plot(LNA_NF_values, power_values, 'r-')
    ylabel('Power (mW)')       % Label for the right axis
    
    xlabel('LNA noise factor (dB)')
    title('ADC behavior with respect to LNA noise factor')
    legend('SNR', 'Power Consumption')
    grid on

end
% This script demonstrates the usage a TX function that integrates the whole TX chain
% The baseband signal is dual tone IQ signal without noise
% 
% This file has no equivalent for TELECOM201/ICS905

% Rev: March 2023, Germain
% Rev: Dec. 2023, Germain

close all;
clear;

addpath(genpath('./subblocks/'))
isOctave = exist('OCTAVE_VERSION', 'builtin') ~= 0;

% Simulation parameters
continuousTimeSamplingRate    = 20e9; % Operating Frequency to emulate the behavior of a continuous time system
Ts_Cont                       = 1/continuousTimeSamplingRate; % Continuous time sampling period
%N_Cont                       = 2^18;     % Number of signal points (@continuous time rate)
N                             = 2^13;     % Number of signal points (@baseband rate)
Test_type_sel                 = 'mod';    % 'onetone' - one-tone sine, 'twotone' - two-tone sine, 'mod' - modulated QAM 16 signal
PA_type_sel                   = 5;

% System properties
BW  = 15e6;     % Signal bandwidth
K   = 1.38e-23; % Boltzmann Constant
T   = 290;      % room temperature
Rin = 50;       % Matching impedance chosen equal to 50

% RF parameters
Flo       = 2.4e9;
BW_rf     = 2*BW;

% PA 
%%% RF Amplification %%%
pa_type = PA_type_sel;
switch pa_type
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


% DAC Specifications
Nbits_DAC   = 10;
Vref_DAC    = 1;
Fs_DAC_or   = 30e6; % DAC sampling frequency aka basebandSamplingRate
Fs_DAC      = continuousTimeSamplingRate/round(continuousTimeSamplingRate/Fs_DAC_or);
dacType     = 'zoh';

% Simulation subproperties
Subsamp_fac   = round(continuousTimeSamplingRate/Fs_DAC);
N_Cont        = N*Subsamp_fac;          % Number of signal points (@continuous time rate)
t_Cont        = (0:(N_Cont-1))*Ts_Cont; % Time vector (@continuous time rate)

Ts_BB         = 1/Fs_DAC;               % Baseband sampling period
t_BB          = 0:Ts_BB:(N-1)*Ts_BB;    % Baseband Time vector

% Signal Characteristics
symbolRate_or           = 15e6;
symbolRate              = Fs_DAC/round(Fs_DAC/symbolRate_or);  % The raw symbol rate : the raw complex QAM symbols are sent at this rate ; Units : Symbols/second
basebandOverSampling    = round(Fs_DAC/symbolRate);

% Baseband (digital) shaping filter
rollOff     = 0.25; % (for RRC filter, single sided output BW is (1+beta)*Rsymb/2 )
symbolSpan  = 25;   % This parameter is related to both the filter length and the attenuation of the stop band

% Instanciate filter
basebandRRC = rcosdesign(rollOff,symbolSpan,basebandOverSampling,'sqrt');

%%% Baseband FAKE Analog filter %%%
Filt_NF    = 0;    %(in dB)

% https://fr.mathworks.com/help/signal/ref/firpmord.html
Filt_rp    = 0.1;         % Passband ripple in dB
Filt_rs    = 45;          % Stopband ripple in dB
Filt_fs    = continuousTimeSamplingRate; % Sampling frequency (Hz)
Filt_f     = [10 15]*1e6;  % Cutoff frequencies (Hz)
Filt_a     = [1 0];        % Desired amplitudes
% Convert the deviations to linear units. 
Filt_dev   = [(10^(Filt_rp/20)-1)/(10^(Filt_rp/20)+1) 10^(-Filt_rs/20)];
% Design the filter
[Filt_n,Filt_fo,Filt_ao,Filt_w] ...
                = firpmord(Filt_f,Filt_a,Filt_dev,Filt_fs);
disp('Designing the TX filter - This takes a while...')
Filt       = firpm(Filt_n,Filt_fo,Filt_ao,Filt_w);

% Input signal
fin_or    = [0.5e6, 0.7e6];         % Input sine frequency
Bin_in    = round(fin_or/Fs_DAC*N); % Determining the input bin
fin       = Bin_in*Fs_DAC/N;

test_type=Test_type_sel;
switch test_type
   case 'onetone'
      %%% one tone signal%%%
      basebandSig = exp(1j*2*pi*fin(1)*t_BB);
   case 'twotone'
      %%% two tone signal%%%
      basebandSig = exp(1j*2*pi*fin(1)*t_BB)+exp(1j*2*pi*fin(2)*t_BB);
   case 'mod'
      %%% Modulated signal
      modSize       = 16; % Modulation order for 16QAM
      nQAMSymbols   = round(N/basebandOverSampling); % Number of QAM symbols to be generated
      inSig         = randi([0 modSize-1],nQAMSymbols,1);      % generate symbols as integer
      % Perform modulation : convert integer symbols to complex symbols
      if isOctave
         qamSig        = qammod(inSig,modSize);
         qamSig        = qamSig/sqrt(mean(abs(qamSig).^2));
      else % Matlab
         qamSig        = qammod(inSig,modSize,'UnitAveragePower',true);
      end
      

      % Apply filter with upsampling to basebandSamplingRate 
      basebandSig   = resample(qamSig,basebandOverSampling,1,basebandRRC);
      % Resample (compared to upfirdn) generates a signal that is exactly the 
      % length we can predict without having to compensate for the delay introduced by the filter
      % https://groups.google.com/d/msg/comp.soft-sys.matlab/UGLNR9vFqhM/c56ZlfUlhhcJ

   otherwise
      %%% one tone signal%%%
      basebandSig = exp(1j*2*pi*fin(1)*t_BB);
end

%%% IQ separation for real baseband signals %%%
[Input_I_unorm,Input_Q_unorm] = complx2cart(basebandSig(:));

% Normalize signal for conversion
% Must use same scale factor for both wave (Take max of both)
normalize_factor    = max( max(abs(Input_I_unorm)),...
                           max(abs(Input_Q_unorm)));
Input_I   = Input_I_unorm/normalize_factor*Vref_DAC;
Input_Q   = Input_Q_unorm/normalize_factor*Vref_DAC;

% Attenuating the signal if necessary
Input_I     = Input_I*10^(-attenuation / 20);
Input_Q     = Input_Q*10^(-attenuation / 20);

%%%%%%%%% TX section %%%%%%%%%
TxOut = TX_proj(Input_I,Input_Q,...                                             % digital baseband signal
            Vref_DAC,Nbits_DAC,Fs_DAC,continuousTimeSamplingRate,dacType,...    % DA conversion
            Filt,Filt_NF,...                                                    % Baseband filter
            Flo,...                                                             % RF carrier frequency
            PA_IIP3,PA_NF,PA_Gain);                                % PA parameters

%%%%%%%%% Power Computations %%%%%%%%%%%%
P_DAC = 2*(2^Nbits_DAC) * Fs_DAC * 1e-13;
disp(['Power consumed at the DAC ' num2str(P_DAC*1e3) ' mW'])

P_UPSAMP = 5 * Flo * 1e-12;
disp(['Power consumed at the up-mixer ' num2str(P_UPSAMP*1e3) ' mW'])

disp(['Power consumed at the PA ' num2str(P_RFAMP*1e3) ' mW'])

P_total = P_DAC + P_UPSAMP + P_RFAMP;
disp(['Total power consumed ' num2str(round(P_total*1e3)) ' mW'])

%%% Plotting %%%
voltsq2mwatt    = 1e3/Rin; % Conversion factor from V^2 to milliWatt
window_number   = 1;
lineSpec_index  = 1;

switch test_type
    case 'mod'
        Bin_sig             = round((Flo/continuousTimeSamplingRate*N_Cont));
        Bin_low_sig         = round((Flo-BW_rf/2)/continuousTimeSamplingRate*N_Cont); % Determining the bandwidth bins
        Bin_high_sig        = round((Flo+BW_rf/2)/continuousTimeSamplingRate*N_Cont); % Determining the bandwidth bins
        win_width_sig       = Bin_high_sig - Bin_low_sig;                             % window width in bins

        Bin_adj_ch          = round(((Flo+BW_rf)/continuousTimeSamplingRate*N_Cont));
        Bin_low_adj_ch      = round((Flo+BW_rf/2)/continuousTimeSamplingRate*N_Cont); % Determining the bandwidth bins
        Bin_high_adj_ch     = round((Flo+3*BW_rf/2)/continuousTimeSamplingRate*N_Cont); % Determining the bandwidth bins
        win_width_adj_ch    = Bin_high_adj_ch - Bin_low_adj_ch;                             % window width in bins

        [SNDR_fk_sig,PS_sig]       = perf_estim(TxOut*sqrt(voltsq2mwatt),Bin_sig,round(win_width_sig/2),[Bin_low_sig, Bin_high_sig]);
        [SNDR_fk_adj,PS_adj_ch]    = perf_estim(TxOut*sqrt(voltsq2mwatt),Bin_adj_ch,round(win_width_adj_ch/2),[Bin_low_adj_ch, Bin_high_adj_ch]);

        display(['The estimated ACPR is: ', num2str(10*log10(PS_sig/PS_adj_ch)), ' dB']);
        display(['The estimated output power is: ', num2str(10*log10(PS_sig)), ' dBm']);

        plot_spectrum(TxOut*sqrt(voltsq2mwatt),2,continuousTimeSamplingRate,1);
        xlabel('Frequency(Hz)')
        ylabel('PSD(dBm/bin)')
        title('TX Output')
        axis([Flo-3*BW,Flo+3*BW,-150,30])

    otherwise
        Bin_sig   = round(((Flo+(fin_or(1)+fin_or(2))/2)/continuousTimeSamplingRate*N_Cont));
        Bin_low   = round((Flo-BW_rf/2)/continuousTimeSamplingRate*N_Cont); % Determining the bandwidth bins
        Bin_high  = round((Flo+BW_rf/2)/continuousTimeSamplingRate*N_Cont); % Determining the bandwidth bins
        win_width = 150;                                                    % window width in bins

        [SNDR,PS]= perf_estim(TxOut*sqrt(voltsq2mwatt),Bin_sig,win_width,[Bin_low, Bin_high]);
        display(['The estimated SQNR is: ', num2str(SNDR), ' dB']);
        display(['The estimated output power is: ', num2str(10*log10(PS)), ' dBm']);

        plot_spectrum(TxOut*sqrt(voltsq2mwatt),2,continuousTimeSamplingRate,1);
        xlabel('Frequency(Hz)')
        ylabel('PSD(dBm/bin)')
        title('TX Output')
        axis([Flo-BW,Flo+BW,-150,30])

end









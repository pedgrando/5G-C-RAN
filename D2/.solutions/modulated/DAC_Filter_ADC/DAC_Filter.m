% This script implements a simulation to analyze the effect of :
% - the DAC
% - the filter
% in terms of ACPR (SNR is not a good metric for the modulated signal)
% in the case of a lowpass complex-valued modulated signal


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

% DAC Specifications
% Nbits_DAC               = 18;
Vref_DAC                = 1;
Fs_DAC                  = 30e6;
basebandSamplingRate    = Fs_DAC;
Ts_BB                   = 1/Fs_DAC; % Baseband sampling period
mode                    = 'ZOH'; % "Zero Padding"

% Filter Specifications
Filt_NF    = 0;      % Ideal noiseles filter
Filt_Fcut  = BW*1.1; % 3dB cutoff frequency is set slightly higher than the signal bandwidth ; this value is not rigorously proper but should be ok for the simulation
% Filt_Order = 6;      % Filter order ; to be changed


% Simulation subproperties
Subsamp_fdac = round(continuousTimeSamplingRate/basebandSamplingRate);
t_Cont       = (0:(N*Subsamp_fdac-1))*Ts_Cont; % Time vector (@continuous time rate)
t_BB         = (0:(N-1))*Ts_BB;                % Time vector (@baseband rate)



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






%%%%%%%%%%%%%%%%% Analysis section %%%%%%%%%%%%%%%%%
% Number of bits of the DAC
Nbits_min = 5;
Nbits_max = 12;
Nbits_DAC_vec = Nbits_min:Nbits_max;

% Filter order
Ford_min = 3;
Ford_max = 9;
Filt_Order_vec = Ford_min:Ford_max;

% Preallocation
SNR_dB = zeros(length(Nbits_DAC_vec),length(Filt_Order_vec));

% SNR parameters
sig_bin_width = 2;
band_lims = [0 BW];
band_lims_bin = round((band_lims/continuousTimeSamplingRate)*(N*Subsamp_fdac))+1;

% Nested loops
for i = 1 : length(Nbits_DAC_vec)
    disp(['Nbits_DAC = ' num2str(Nbits_DAC_vec(i)) ' bits (' num2str(i) '/' num2str(length(Nbits_DAC_vec)) ')'])

    % DAC
    Nbits_DAC     = Nbits_DAC_vec(i);
    dacOutput_I   = DAC(I_norm,Nbits_DAC,Vref_DAC,mode,Fs_DAC,continuousTimeSamplingRate);
    dacOutput_Q   = DAC(Q_norm,Nbits_DAC,Vref_DAC,mode,Fs_DAC,continuousTimeSamplingRate);

    disp(['Simulating filter orders:' num2str(Filt_Order_vec)] )
    for j = 1 : length(Filt_Order_vec)
        
        disp(['Filt_Order = ' num2str(Filt_Order_vec(j)) ' (' num2str(j) '/' num2str(length(Filt_Order_vec)) ')'])

        % Filter (due to numerical issue, the filter has to be instanciated as SOS)
        Filt_Order                = Filt_Order_vec(j);
        [Filt_z,Filt_p,Filt_k]    = butter(Filt_Order,Filt_Fcut/(continuousTimeSamplingRate/2));
        Filt_sos                  = zp2sos(Filt_z,Filt_p,Filt_k);
        % Apply filter
        filtOutput_I              = sosfilt(Filt_sos,dacOutput_I);
        filtOutput_Q              = sosfilt(Filt_sos,dacOutput_Q);
        
        disp('Average power on 50 ohm at the output of the filter:')
        Vrms_filt_out = sqrt(mean(abs(filtOutput_I).^2));
        Pavg_filt_out = Vrms_filt_out^2/Rin;
        disp([num2str(10*log10(Pavg_filt_out/1e-3)) ' dBm'])

        
        % ACPR
        ACPR_dB(i,j) = compute_ACPR_lowpass_realval(filtOutput_I+1i*filtOutput_Q,[0 BW],2*BW+BW*0.8*[-1 1],continuousTimeSamplingRate) ;
        
    end
    disp(' ')
end

%%%%%%%%%%%%%%%%% Plot section %%%%%%%%%%%%%%%%%
% Prepare legend entries
legend_entries_filt_ord = [ repmat('Filt. ord. =',length(Filt_Order_vec),1) num2str(Filt_Order_vec')];
legend_entries_DAC_bits = [ repmat('DAC bits =',length(Nbits_DAC_vec),1) num2str(Nbits_DAC_vec')];


figure
subplot(1,2,1)
plot(Nbits_DAC_vec,ACPR_dB,'s-')
set(gca, 'XTick', Nbits_DAC_vec);
xlabel('Number of bits of the DAC')
ylabel('ACPR [dB]')
legend(cellstr(legend_entries_filt_ord),'location','northeast')

subplot(1,2,2)
plot(Filt_Order_vec,ACPR_dB','s-')
set(gca, 'XTick', Filt_Order_vec);
xlabel('Filter order')
ylabel('ACPR [dB]')
legend(cellstr(legend_entries_DAC_bits),'location','northwest')




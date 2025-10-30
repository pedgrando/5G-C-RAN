% This script implements a simulation to analyze the effect of :
% - the DAC
% - the filter using an FIR filter (and not an IIR filter)
% in terms of SNR and ACPR
% in the case of a lowpass real-valued single-tone signal

% Germain PHAM, 17 Oct. 2024

% Simulation parameters
continuousTimeSamplingRate = 30e6*100; % Operating Frequency to emulate the behavior of a continuous time system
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
% https://fr.mathworks.com/help/signal/ref/kaiserord.html
Filt_NF    = 0;      % Ideal noiseles filter
Filt_Fcut  = BW;     % 
% The following parameters will be changed again later in the script
Filt_transition_BW        = 0.05; % Percentage of the bandwidth to be used for the transition band
Filt_f_pass               = Filt_Fcut - BW*Filt_transition_BW;
Filt_f_stop               = Filt_Fcut + BW*Filt_transition_BW;
Filt_passband_ripple      = 0.1; % in dB
Filt_stopband_attenuation = 30; % in dB
mags = [1 0];
devs = abs(mags-10.^(-[Filt_passband_ripple Filt_stopband_attenuation]/20));

% [n,Wn,beta,ftype] = kaiserord(fcuts,mags,devs,fsamp);
% hh = fir1(n,Wn,ftype,kaiser(n+1,beta),'noscale');


% Simulation subproperties
Subsamp_fdac = round(continuousTimeSamplingRate/basebandSamplingRate);
t_Cont       = (0:(N*Subsamp_fdac-1))*Ts_Cont; % Time vector (@continuous time rate)
t_BB         = (0:(N-1))*Ts_BB;                % Time vector (@baseband rate)

% Input Signal Specifications
fin_or    = 0.9*BW;    % Input sine frequency
Bin_in    = round(fin_or/basebandSamplingRate*N); % Determining the input bin
fin       = Bin_in*Fs_DAC/N;
Ain       = 1;
% Input signal
Input     = Ain*sin(2*pi*fin*t_BB+rand()*2*pi);



%%%%%%%%%%%%%%%%% Analysis section %%%%%%%%%%%%%%%%%
% Number of bits of the DAC
Nbits_min = 5;
Nbits_max = 12;
Nbits_DAC_vec = Nbits_min:Nbits_max;

% Filter sharpness
F_transBW_min          = 0.05;
F_transBW_max          = 0.25;
F_transBW_step         = 0.05;
Filt_transition_BW_vec = F_transBW_min:F_transBW_step:F_transBW_max;

% Preallocation
Filt_Order_vec = zeros(1,length(Filt_transition_BW_vec));
SNR_dB = zeros(length(Nbits_DAC_vec),length(Filt_transition_BW_vec));
ACPR_dB = zeros(length(Nbits_DAC_vec),length(Filt_transition_BW_vec));
signal_output_mat = zeros(length(Nbits_DAC_vec),length(Filt_transition_BW_vec),N*Subsamp_fdac);

% SNR parameters
sig_bin_width = 2;
band_lims = [0 BW];
band_lims_bin = round((band_lims/continuousTimeSamplingRate)*(N*Subsamp_fdac))+1;

% Nested loops
for i = 1 : length(Nbits_DAC_vec)
    disp(['Nbits_DAC = ' num2str(Nbits_DAC_vec(i)) ' bits (' num2str(i) '/' num2str(length(Nbits_DAC_vec)) ')'])

    % DAC
    Nbits_DAC   = Nbits_DAC_vec(i);
    dacOutput   = DAC(Input',Nbits_DAC,Vref_DAC,mode,Fs_DAC,continuousTimeSamplingRate);

    % disp(['Simulating filter orders:' num2str(Filt_transition_BW_vec)] )
    for j = 1 : length(Filt_transition_BW_vec)
        
        disp(['Filt_transition_BW = ' num2str(Filt_transition_BW_vec(j)) ' (' num2str(j) '/' num2str(length(Filt_transition_BW_vec)) ')'])

        % Filter (due to numerical issue, the filter has to be instanciated as SOS)
        Filt_transition_BW        = Filt_transition_BW_vec(j);
        Filt_f_pass               = Filt_Fcut - BW*Filt_transition_BW;
        Filt_f_stop               = Filt_Fcut + BW*Filt_transition_BW;

        disp('Designing the filter')
        [n,Wn,beta,ftype] = kaiserord([Filt_f_pass Filt_f_stop],mags,devs,continuousTimeSamplingRate);
        Filt_Order_vec(j) = n;
        fake_analog_lp_filter = fir1(n,Wn,ftype,kaiser(n+1,beta),'scale'); 
        % 'scale' normalizes the coefficients so that the magnitude response of the filter at the center of the passband is 1 (0 dB).
        disp('Applying the filter to the DAC output')
        filtOutput = filtfilt(fake_analog_lp_filter,1,dacOutput);
        
        disp('Average power on 50 ohm at the output of the filter:')
        Vrms_filt_out = sqrt(mean(abs(filtOutput).^2));
        Pavg_filt_out = Vrms_filt_out^2/Rin;
        disp([num2str(10*log10(Pavg_filt_out/1e-3)) ' dBm'])

        % Log signal output
        signal_output_mat(i,j,:) = filtOutput;
        
        % SNR
        SNR_dB(i,j) = perf_estim(filtOutput,Bin_in+1,sig_bin_width,band_lims_bin) ;
        ACPR_dB(i,j) = compute_ACPR_lowpass_realval(filtOutput,[0 BW],2*BW+BW*0.8*[-1 1],continuousTimeSamplingRate) ;
        
    end
    disp(' ')
end

%%%%%%%%%%%%%%%%% Plot section %%%%%%%%%%%%%%%%%
% Prepare legend entries
legend_entries_filt_ord = [ repmat('Trans. BW. (%) =',length(Filt_transition_BW_vec),1) num2str(100*Filt_transition_BW_vec')];
legend_entries_DAC_bits = [ repmat('DAC bits =',length(Nbits_DAC_vec),1) num2str(Nbits_DAC_vec')];


figure
subplot(1,2,1)
plot(Nbits_DAC_vec,SNR_dB,'s-')
set(gca, 'XTick', Nbits_DAC_vec);
xlabel('Number of bits of the DAC')
ylabel('SNR [dB]')
legend(cellstr(legend_entries_filt_ord),'location','southeast')

subplot(1,2,2)
plot(100*Filt_transition_BW_vec,SNR_dB','s-')
set(gca, 'XTick', 100*Filt_transition_BW_vec);
xlabel('Transition bandwidth [%]')
ylabel('SNR [dB]')
legend(cellstr(legend_entries_DAC_bits),'location','northwest')


figure
subplot(1,2,1)
plot(Nbits_DAC_vec,ACPR_dB,'s-')
set(gca, 'XTick', Nbits_DAC_vec);
xlabel('Number of bits of the DAC')
ylabel('ACPR [dB]')
legend(cellstr(legend_entries_filt_ord),'location','northeast')

subplot(1,2,2)
plot(100*Filt_transition_BW_vec,ACPR_dB','s-')
set(gca, 'XTick', 100*Filt_transition_BW_vec);
xlabel('Transition bandwidth [%]')
ylabel('ACPR [dB]')
legend(cellstr(legend_entries_DAC_bits),'location','northwest')




% Spectral analysis
win_vec = blackman(N*Subsamp_fdac);
win_vec = reshape(win_vec,1,1,[]);
win_mat = repmat(win_vec,length(Nbits_DAC_vec),length(Filt_Order_vec),1);
signal_output_mat_win = signal_output_mat.*win_mat;
% FFT
signal_output_mat_fft = fftshift(fft(signal_output_mat_win,[],3),3);

% zero-centered frequency range
fshift = (-(N*Subsamp_fdac)/2:(N*Subsamp_fdac)/2-1)*(continuousTimeSamplingRate/(N*Subsamp_fdac))/1e6; 

% Plot the spectrum, gather all the orders filters for a given number of bits
disp(' ')
% disp('Affichage des spectres, soyez patient, c''est un peu long...')
% for i = 1 : length(Nbits_DAC_vec)
plot_select = [1 fix(length(Nbits_DAC_vec)/2) length(Nbits_DAC_vec)];
for i = plot_select
    % DAC
    Nbits_DAC   = Nbits_DAC_vec(i);

    figure
    plot(fshift,squeeze(10*log10(abs(signal_output_mat_fft(i,:,:)).^2)))
    xlabel('Frequency [MHz]')
    ylabel('Power [dB]')
    title(['Spectrum of the output signal for ' num2str(Nbits_DAC) ' bits DAC'])
    legend(cellstr(legend_entries_filt_ord),'location','northeast')
    xlim([0 100])
end



% Conclusions:
% Ici, les courbes sont un peu plus complexes à analyser.
% SNR: Inband : signal + bruitQuantif
% - le nombre de bits du DAC change Le bruit uniquement -> SNR change avec le nombre de bits du DAC ; normal
% - la largeur de la bande de transition change un peu Le bruit et le signal non égalitairement
% -> SNR change un peu avec la largeur de la bande de transition

% ACPR: Outband : replique du signal >> bruitQuantif
% - le nombre de bits du DAC change Le bruit uniquement mais la réplique du signal ne change pas
% -> ACPR ne change pas avec le nombre de bits du DAC (sauf quand le filtre est super mauvais pour modifier le signal inband, visible pour "25%")
% - la largeur de la bande de transition change un peu Le bruit et le signal non égalitairement
%   les ripples sont très variables, ce qui fait que le bruit intégré dans la bande adjacente est très variable, ce qui explique la variabilité bizarre de l'ACPR
% -> ACPR change sensiblement avec la largeur de la bande de transition
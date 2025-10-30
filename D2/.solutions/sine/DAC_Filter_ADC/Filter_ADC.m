% This script implements a simulation to analyze the effect of :
% - the filter (butterworth filter)
% - the ADC
% in terms of SNR
% in the case of a baseband real-valued single-tone signal

% Germain PHAM, 17 Oct. 2024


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

% Input Signal Specifications
fin_or    = 0.9*BW;    % Input sine frequency
Bin_in    = round(fin_or/basebandSamplingRate*N); % Determining the input bin
fin       = Bin_in*Fs_ADC/N;
Ptx_dBm   = 20; %dBm
rx_Vrms   = watt2Vrms(dBm2watt(Ptx_dBm)*channel_attenuation,Rin);
rx_Ain    = rx_Vrms*sqrt(2);
% Input signal
rx_sine         = rx_Ain*sin(2*pi*fin*t_Cont+rand()*2*pi);
rx_AntennaNoise = randn(size(rx_sine))*sqrt(K*T*continuousTimeSamplingRate/2*Rin);
rx_Input        = rx_sine + rx_AntennaNoise;
% 10*log10(var(rx_sine)/(var(rx_AntennaNoise)/(continuousTimeSamplingRate/2/BW)))
% -> SNR=81dB for close case
% -> SNR=21dB for far case

% Check values
rx_Input_rms = sqrt(var(rx_Input));
rx_Input_pow = rx_Input_rms^2/Rin;
rx_Input_dBm = watt2dBm(rx_Input_pow); % this does not match signal power when noise is too high
disp(['Input power at RX antenna: ' num2str(rx_Input_dBm) ' dBm'])
% Input power at RX antenna: -23 dBm for close case
% Input power at RX antenna: -73.5 dBm for far case, here the noise is significant enough to make the avg pow > signal pow.
if var(rx_sine) > var(rx_AntennaNoise)
    disp('(The signal is dominant)')
else
    disp('(The noise is dominant)')
end



% SNR at LNA input (unilateral computation ; reduce by 3dB for bilateral noise integration)
SNR_LNA_input = perf_estim(rx_Input,Bin_in+1,sig_bin_width,band_lims_bin);
% -> SNR_LNA_input == 80.9 for close case
% -> SNR_LNA_input == 21 for far case

% theoretical check
theoretical_noise_pow_unilateral = -173.8 + 10*log10(BW); %dBm
theoretical_SNR = Ptx_dBm + 10*log10(channel_attenuation) - theoretical_noise_pow_unilateral;
% -> theoretical_SNR == 80.8 for close case
% -> theoretical_SNR == 21 for far case


% Gain computation: 
Prx_dBm = -23; %(dBm) highest received power level 20dBm+10*log10((lambda/(4*pi*1.4))^2) 
equivalent_rms_voltage          = watt2Vrms(dBm2watt(Prx_dBm),Rin);
equivalent_peak_voltage_sine    = equivalent_rms_voltage*sqrt(2);
voltage_gain                    = Vref_ADC/equivalent_peak_voltage_sine;
power_gain_dB                   = 10*log10(voltage_gain^2);
% -> power_gain_dB == 33dB
disp(['The calculated power gain to fit the received signal to the ADC Full scale is : ' num2str(power_gain_dB) ' dB'])

RX_gain_dB = 33; %dB --> no margin for ADC saturation here ! Noise may do !!!
disp(['The chosen RX gain is set to : ' num2str(RX_gain_dB) ' dB'])



% Ideal LNA
LNA_output = rx_Input(:)*10^(RX_gain_dB/20);

disp(['max |sig lna out| = ' num2str(max(abs(LNA_output)))])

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
signal_after_adc_mat = zeros(length(Nbits_ADC_vec),length(Filt_Order_vec),N);
signal_before_adc_mat = zeros(1,length(Filt_Order_vec),N*Subsamp_fadc);


% SNR parameters
sig_bin_width = 2;
band_lims = [0 BW];
band_lims_bin = round((band_lims/Fs_ADC)*(N))+1;

% Nested loops : loop over filter order first
delay_ADC = 0;
for i = 1:length(Filt_Order_vec)
    Filt_Order = Filt_Order_vec(i);

    % Filter (due to numerical issue, the filter has to be instanciated as SOS)
    [Filt_z,Filt_p,Filt_k]    = butter(Filt_Order,Filt_Fcut/(continuousTimeSamplingRate/2));
    Filt_sos                  = zp2sos(Filt_z,Filt_p,Filt_k);
    filtOutput                = sosfilt(Filt_sos,LNA_output);

    disp(['Filter order : ' num2str(Filt_Order)])
    disp(['max |sig filt out| = ' num2str(max(abs(filtOutput)))])

    signal_before_adc_mat(1,i,:) = filtOutput;

    % Loop over ADC resolution
    for j = 1:length(Nbits_ADC_vec)
        Nbits_ADC = Nbits_ADC_vec(j);
        % ADC
        adcOutput = ADC(filtOutput,Nbits_ADC,Vref_ADC,Fs_ADC,delay_ADC,continuousTimeSamplingRate);
        % simple_plot_spectrum(adcOutput,Fs_ADC)
        % title(['Nbits_ADC ='  num2str(Nbits_ADC) ' ; Filt. ord. ='  num2str(Filt_Order)])

        % Log signal output
        signal_after_adc_mat(j,i,:) = adcOutput;

        % SNR computation
        SNR_dB(j,i) = perf_estim(adcOutput,Bin_in+1,sig_bin_width,band_lims_bin);
    end
end


% Comments : 
% In the close case, it is checked that the amplitude of the signal at output of
% LNA is close to 1 as expected. 

% When the sine is dominant (close case), the filter causes a small attenuation
% of the "composite"(*) signal. This attenuation reduces when the filter order
% increases ; it is decided not to compensate it because the filter gain
% obtained with freqz is equal to 1.

% (*) composite signal = signal + noise

% When the noise is dominant (far case), the filter causes a large attenuation
% of the composite signal which is expected since the filter removes a lot of
% out of band noise. 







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


% The plots for the close case show how the SNR increases with the ADC
% resolution and sets to a plateau around 80dB (thermal noise?).

% Filter order in that case slightly impacts the performance but less
% significantly than ADC resolution

% For the far case, when the resolution of the ADC is too low (<=11 bits), the
% SNR is very bad and stays around 7dB whatever the filter order. When the
% resolution of the ADC gets>11 bits, the SNR increases and sets to a plateau
% around 20dB (thermal noise?) for resolution >=16 bits.

% The effect of the filter order is more complicated than for the close case.
% When the resolution is "low" (<12bits), the filter order has no impact on the SNR. (it
% stays bad) When the resolution is high enough, the filter order has an impact
% on the SNR similar to the close case.

% As a conclusion, the minimum ADC resolution to achieve an SNR>10dB is 12 bits for any filter order.
% I will consider using 13bits ADC to have a margin with a filter order of 3. 


% Spectral analysis
%  ADC Input
win_vec = blackman(N*Subsamp_fadc);
win_vec = reshape(win_vec,1,1,[]);
win_mat = repmat(win_vec,length(Filt_Order_vec),1);
signal_before_adc_mat_win = signal_before_adc_mat.*win_mat;
% FFT
signal_before_adc_mat_fft = fftshift(fft(signal_before_adc_mat_win,[],3),3);

% ADC Output
win_vec = blackman(N);
win_vec = reshape(win_vec,1,1,[]);
win_mat = repmat(win_vec,length(Nbits_ADC_vec),length(Filt_Order_vec),1);
signal_after_adc_mat_win = signal_after_adc_mat.*win_mat;
% FFT
signal_after_adc_mat_fft = fftshift(fft(signal_after_adc_mat_win,[],3),3);

% zero-centered frequency range
f = (-N/2:N/2-1)*Fs_ADC/N;
f = f/1e6; % in MHz

% Plot the spectrum, gather all the orders filters for a given number of bits
disp(' ')
disp('Affichage des spectres, soyez patient, c''est un peu long...')
for i = 1 : length(Nbits_ADC_vec)
    % ADC
    Nbits_ADC   = Nbits_ADC_vec(i);

    % Plot ADC output
    figure
    plot(f,10*log10(abs(squeeze(signal_after_adc_mat_fft(i,:,:))).^2))
    title(['Filt. ord. = ' num2str(Filt_Order)])
    xlabel('Frequency [MHz]')
    ylabel('Power [dB]')
    title(['ADC bits = ' num2str(Nbits_ADC)])
    legend(cellstr(legend_entries_filt_ord))

end

% zero-centered frequency range
f_ct = (-(N*Subsamp_fadc)/2:(N*Subsamp_fadc)/2-1)*continuousTimeSamplingRate/(N*Subsamp_fadc);
f_ct = f_ct/1e6; % in MHz

% Plot ADC input
figure
plot(f_ct,10*log10(abs(squeeze(signal_before_adc_mat_fft(1,:,:))).^2))
xlabel('Frequency [MHz]')
ylabel('Power [dB]')
legend(cellstr(legend_entries_filt_ord))


% Conclusion : Les spectres montrent que pour une résolution
% inférieur à 12 bits, il y a de la distorsion nonlinéaire.
% En fait, pour des résolutions inférieures à 12 bits, quand le signal composite
% est très faible, le quantificateur oscille autour de 0 entre quelques
% niveaux de quantification. Cela crée des harmoniques qui sont visibles sur le
% spectre. Ce qui détruit le SNR.

% La question est maintenant : que dit la théorie ?
% Il faudra poser le calcul proprement pour vérifier que la simulation est
% correcte.
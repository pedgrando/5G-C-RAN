% This script demonstrates the use of the rfLNA function
% - with a thermally noised RF sinusoidal input signal

% Rev: March 2022, Chadi+Germain
% Rev: March 2023, Germain

close all;
clear;

% Simulation parameters
continuousTimeSamplingRate = 19.98e9; % Operating Frequency to emulate the behavior of a continuous time system
Ts_Cont                    = 1/continuousTimeSamplingRate; % Continuous time sampling period
N_Cont                     = 2^18;   % Number of signal points (@continuous time rate)

% System properties
BW  = 15e6;     % Signal bandwidth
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

Pin             = -20;  % Pin in dBm
Ain             = sqrt(10.^((Pin-30)/10)*2*Rin);
AntennaNoise    = randn(1,N_Cont)*sqrt(K*T*continuousTimeSamplingRate/2*Rin);
in              = Ain*sin(2*pi*fin*t_Cont+rand()*2*pi)+AntennaNoise; % Input signal

%%% FAZER VARIAR O NF ATÉ A MENOR DISTÂNCIA FICAR ACEITÁVEL -> PLOTAR
%%% GRÁFICO SNR_OUT vs NF

% LNA parameters
LNA_Gain    = 15; % (dB)
LNA_NF_plot = 2.5; % (dB) just for plotting
LNA_NF      = (0.5:0.5:4.5);  % (dB)
LNA_IIP3    = 0; % (dBm)

P_LNA = zeros(length(LNA_NF));
SNR_out = zeros(length(LNA_NF));
SNR_in = zeros(length(LNA_NF));

for j=1:1000
for i=1:length(LNA_NF)

    % Operate LNA
    LNA_out     = rfLNA(in,LNA_Gain,LNA_NF(i),LNA_IIP3,Rin,continuousTimeSamplingRate/2);

    %%%%% SNR estimation %%%%%
    % Compute bins
    Bin_low   = round((Flo-BW)/continuousTimeSamplingRate*N_Cont); % Determining the bandwidth bins
    Bin_high  = round((Flo+BW)/continuousTimeSamplingRate*N_Cont); % Determining the bandwidth bins
    win_width = 5; % window width in bins
    % Compute SNR on specified bins
    SNR_in(i)  = SNR_in(i) + perf_estim(in,Bin_in,win_width,[Bin_low Bin_high]);
    SNR_out(i)   = SNR_out(i) + perf_estim(LNA_out,Bin_in,win_width,[Bin_low Bin_high]);
    
    %%%%%%%%%%%%% Power Consumption %%%%%%%%%%%%%%%%%%%
    P_LNA(i) = P_LNA(i) + (1e-2)/(10^(LNA_NF(i)/10)-1);

end
end

SNR_out = SNR_out./1000;
SNR_in  = SNR_in./1000;


%%%%%%%%%%%%%%%%% PLOTING SIMULATION %%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%%

% Operate LNA
LNA_out     = rfLNA(in,LNA_Gain,LNA_NF_plot,LNA_IIP3,Rin,continuousTimeSamplingRate/2);

%%%%% SNR estimation %%%%%
% Compute bins
Bin_low   = round((Flo-BW_rf/2)/continuousTimeSamplingRate*N_Cont); % Determining the bandwidth bins
Bin_high  = round((Flo+BW_rf/2)/continuousTimeSamplingRate*N_Cont); % Determining the bandwidth bins
win_width = 5; % window width in bins
% Compute SNR on specified bins
SNR_in_plot    = perf_estim(in,Bin_in,win_width,[Bin_low Bin_high]);
SNR_out_plot   = perf_estim(LNA_out,Bin_in,win_width,[Bin_low Bin_high]);
% Display results
disp(['The SNR at the LNA input is ',num2str(SNR_in_plot),' dB'])
disp(['The SNR at the LNA output is ',num2str(SNR_out_plot), ' dB'])

%%%%%%%%%%%%% Power Consumption %%%%%%%%%%%%%%%%%%%
P_LNA_plot = (1e-2)/(10^(LNA_NF_plot/10)-1);
disp(['The power dissipation in the LNA is ',num2str(P_LNA_plot*1e3),' mW'])

%%%%%%%%%%%% Plotting %%%%%%%%%%%%
voltsq2mwatt        = 1e3/Rin; % Conversion factor from V^2 to milliWatt
window_number       = 1;
lineSpec_index      = 1;
fullband_spectrum   = false;

figure
plot_spectrum(LNA_out*sqrt(voltsq2mwatt),window_number,continuousTimeSamplingRate,lineSpec_index,fullband_spectrum);
hold on
plot_spectrum(in*sqrt(voltsq2mwatt),window_number,continuousTimeSamplingRate,lineSpec_index+1);
hold off
legend('output','input')
xlabel('frequency (Hz)')
ylabel('PSD (dBm/bin)')
grid on


figure
yyaxis left
plot(LNA_NF,  SNR_in-SNR_out, 'b--')
ylabel('Simulated NF (dB)')    % Label for the left axis

yyaxis right
plot(LNA_NF, P_LNA, 'r-')
ylabel('Power (mW)')       % Label for the right axis

xlabel('NF (dB)')
title('LNA behavior with respect to its noise factor')
grid on
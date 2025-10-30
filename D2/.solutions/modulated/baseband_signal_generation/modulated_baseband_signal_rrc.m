% Un script pour analyser la generation des signaux modulés en bande de base
% avec un filtrage de Nyquist
% Ici j'expérimente différentes méthodes de filtrage pour voir les différences

isOctave = exist('OCTAVE_VERSION', 'builtin') ~= 0;
addpath(genpath('../subblocks/signal_analysis_and_performance_function/'));


% Modulated signal
modSize     = 16;                                % Modulation order for 16QAM
nQAMSymbols = 2^13;                              % Number of QAM symbols to be generated
inSig       = randi([0 modSize-1],nQAMSymbols,1);% generate symbols as integer
Fsymb       = 20e6;                              % Symbol rate (20 Msym/s)
Fs          = 30.72e6;                           % Sampling frequency

% Perform modulation : convert integer symbols to complex symbols
if isOctave
    qamSig        = qammod(inSig,modSize);
    qamSig        = qamSig/sqrt(mean(abs(qamSig).^2));
else % Matlab
    qamSig        = qammod(inSig,modSize,'UnitAveragePower',true);
end

GCD_Fs_Fsymb = gcd(Fs,Fsymb);
up_factor    = Fs/GCD_Fs_Fsymb;
dw_factor    = Fsymb/GCD_Fs_Fsymb;

Fs_up = Fs*up_factor;

qamSig_upsampled = zeros(length(qamSig)*up_factor,1);
qamSig_upsampled(1:up_factor:end) = qamSig;

% Design the RRC filter
rolloff = 0.5;
span    = 20;
sps     = up_factor;
rrcFilter = rcosdesign(rolloff,span,sps,'sqrt');
rcFilter = rcosdesign(rolloff,span,sps,'normal');

% Filter the signal : delay
qamSig_rrc_filt = filter(rcFilter,1,qamSig_upsampled);
% Filter the signal : no delay
qamSig_rrc_filtfilt = filtfilt(rrcFilter,1,qamSig_upsampled);

qamSig_dw_A = qamSig_rrc_filt(1:dw_factor:end);
qamSig_dw_B = qamSig_rrc_filtfilt(1:dw_factor:end);
qamSig_dw_C = resample(qamSig,up_factor,dw_factor,rcFilter);

% fix scaling issue
qamSig_dw_B = qamSig_dw_B/sqrt(var(qamSig_dw_B(100:end)))*sqrt(var(qamSig_dw_A(100:end)));
qamSig_dw_C = qamSig_dw_C/sqrt(var(qamSig_dw_C(100:end)))*sqrt(var(qamSig_dw_A(100:end)));

% Plot spectrum
simple_plot_spectrum(qamSig_dw_A,Fs);
title('Normal filtering with RC filter (non-sqrt)');
simple_plot_spectrum(qamSig_dw_B,Fs);
title('Filtfilt filtering with RRC filter (sqrt)');
simple_plot_spectrum(qamSig_dw_C,Fs);
title('Resample filtering with RC filter (non-sqrt)');

% compute delay of the filter: 
delay = length(rcFilter)/2;
delay_dw = ceil(delay/dw_factor);

% Plot time domain waveforms
figure
plot(0:1/Fs:(length(qamSig_dw_A(delay_dw:end))-1)/Fs,abs(qamSig_dw_A(delay_dw:end)));
hold on
plot(0:1/Fs:(length(qamSig_dw_B)-1)/Fs,abs(qamSig_dw_B));
plot(0:1/Fs:(length(qamSig_dw_C)-1)/Fs,abs(qamSig_dw_C));
legend('Normal filtering with RC filter (non-sqrt) (delay compensated manually)',...
        'Filtfilt filtering with RRC filter (sqrt)',...
        'Resample filtering with RC filter (non-sqrt)');
xlabel('Time (s)');
ylabel('Amplitude');
ylim([0 0.15]);
xlim([0 4e-6]);

% Observations:
% - Filtfilt génère un très fort transitoire au début du signal.
% - Filtfilt colle exactement avec resample après un transitoire
% - Normal filter et Filtfilt/resample ne collent pas parfaitement mais sont semblables

% Commentaires:
% - on aurait pu penser que Normal filter colle avec resample car ils utilisent
%   le même filtre (RC) mais ce n'est pas le cas
%   - ceci s'explique par l'implémentation particulière de resample qui compense
%     le retard de filtrage
% - resample et filtfilt collent parfaitement après le transitoire. Je décide
%   donc que resample est la fonction à toujours utiliser à partir de maintenant. 

% Trajectoire
figure
plot(qamSig_dw_C(1:500))

% On devine vaguement des points d'intersection mais on a clairement pas les
% conditions pour faire un simple downsampling et récupérer la séquence
% originale. 
% 
% De toute façon, si l'on y réfléchit bien il n'existe aucune sous-séquence à
% 30.72MSpS qui peuvent coincider avec celle à 20MSpS ; il faut obligatoirement
% refiltrer et décimer !


recover_qam_kaiser = resample(qamSig_dw_C,dw_factor,up_factor);

% design the matching RC filter
rolloff = 0.5;
span    = 20;
sps     = dw_factor;
rcFilter_dw = rcosdesign(rolloff,span,sps,'normal');

recover_qam_rcfilter = resample(qamSig_dw_C,dw_factor,up_factor,rcFilter_dw);

% fix scaling
recover_qam_kaiser = recover_qam_kaiser/sqrt(var(recover_qam_kaiser))*sqrt(var(qamSig));
recover_qam_rcfilter = recover_qam_rcfilter/sqrt(var(recover_qam_rcfilter))*sqrt(var(qamSig));

figure
plot(abs(recover_qam_kaiser(1:nQAMSymbols)))
hold on
plot(abs(recover_qam_rcfilter(1:nQAMSymbols)))
plot(abs(qamSig))
legend('Kaiser filter','Matched RC filter','Original signal');
xlabel('Samples');
ylabel('Amplitude');
xlim([0 50]);

% On voit que le filtre RC matche mieux le signal original que le filtre Kaiser

% Constellation
figure
scatterplot(recover_qam_kaiser(1:nQAMSymbols));
title('Kaiser filter');
figure
scatterplot(recover_qam_rcfilter(1:nQAMSymbols));
title('Matched RC filter');

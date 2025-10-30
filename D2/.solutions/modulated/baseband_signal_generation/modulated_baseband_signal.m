% Germain PHAM, 18 Octobre 2024

addpath(genpath('../subblocks/signal_analysis_and_performance_function/'));

% Un script pour analyser la generation des signaux modulés en bande de base

isOctave = exist('OCTAVE_VERSION', 'builtin') ~= 0;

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

% Ici, on a un problème car la fréquence d'échantillonnage n'est pas un multiple de la fréquence symbole
% On va donc devoir utiliser une méthode de sur-échantillonnage rationnel

GCD_Fs_Fsymb = gcd(Fs,Fsymb);
up_factor    = Fs/GCD_Fs_Fsymb;
dw_factor    = Fsymb/GCD_Fs_Fsymb;

qamSig_30p72M = resample(qamSig,up_factor,dw_factor);

% Plot spectrum
simple_plot_spectrum(qamSig_30p72M,Fs);
title('QAM 20MSymS, 30.72 MSps');
simple_plot_spectrum(qamSig,Fsymb);
title('QAM 20MSymS, 20 MSps');

% Plot time domain waveforms
figure
stem(0:1/Fs:(length(qamSig_30p72M)-1)/Fs,abs(qamSig_30p72M));
hold on
stem(0:1/Fsymb:(length(qamSig)-1)/Fsymb,abs(qamSig));
legend('30.72 MSps/s','20 MSps/s');
xlabel('Time (s)');
ylabel('Amplitude');
title('QAM 16QAM time domain waveforms');
xlim([0 6e-6]);
grid on

% Trajectory in the complex plane
figure
plot(real(qamSig_30p72M),imag(qamSig_30p72M));
xlabel('Real part');
ylabel('Imaginary part');
title('QAM 16QAM trajectory');
grid on

% Conclusion:
% On voit à partir des graph stem que le signal échantillonné à 30.72 MSps a des points d'échantillonnage différents de ceux à 20 MSps. 
% C'est tautologique mais c'est ce qu'il faut bien voir ici. 
% 
% Par ailleurs, on peut voir dans la trajectoire que le signal n'a pas vraiment de forme cohérente par rapport à une constellation 16QAM. 
% Il n'y pas d'instant temporel adapté pour échantillonner le signal à 30.72 MSps pour récupérer le signal à 20 MSps. 
% C'est tautologique mais c'est ce qu'il faut bien voir ici. 

% Ré-échantillonnage pour voir : 
recover = resample(qamSig_30p72M,dw_factor,up_factor);

% Plot time domain waveforms
figure
stem(0:1/Fsymb:(length(recover)-1)/Fsymb,abs(recover));
hold on
stem(0:1/Fsymb:(length(qamSig)-1)/Fsymb,abs(qamSig));
legend('Recover 20 MSps/s','20 MSps/s');
xlabel('Time (s)');
ylabel('Amplitude');
title('QAM 16QAM time domain waveforms');
xlim([0 6e-6]);
grid on

% On peut voir que la version "recovered" ne colle pas exactement à la version originale. Le filtrage mise en oeuvre ici est clairement non Nyquist.

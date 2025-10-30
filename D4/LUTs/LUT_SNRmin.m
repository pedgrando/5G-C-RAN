%% Build minimum SNR's LUT for different channels, constellations, and equalizations

%% Parameters
Fmax = 10^(-2);                    % Maximum FER
N = 100;                           % Frame length (symbols)
Constellations = [2 8 16];         % Constellation sizes
Channels       = [1 2 3];          % 1: BPSK ; 2: 8-QAM ; 3: 16-QAM
Equalizers     = [1 2];            % 1: ZF   ; 2: DFE
Bits_coeff     = log2(Constellations);

%% Calculation
% ---- Matrix (Channels x Constellations x Equalizers) ---------------------
SNRmin = zeros(length(Channels), length(Constellations), length(Equalizers));
SNRmin(:,:,1) = [
     9  12.5   ; ...
          ; ...
    ];
SNRmin(:,:,2) = [
      9  13  ; ...
          ; ...
    ];
% --------------------------------------------------------------------------

save('LUTs/SNRmin.mat');
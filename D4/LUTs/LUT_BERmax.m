%% Find maximum BER values from maximum FER values

%% Parameters
Fmax = 10^(-2);                    % Maximum FER
N = 100;                           % Frame length (symbols)
Constellations = [2 8 16];         % Constellation sizes
Bits_coeff = log2(Constellations);

%% Calculation
% ---- Line vector (1 x Constellations) ---
BERmax = FERtoBER(Fmax,N,Constellations);
% -----------------------------------------

save('LUTs/BERmax.mat');
%% 
%% Plot the Bit Error Rate (BER) of a communication system with different equalizers and channels
%%
%% Author : Pedro Antonio Bruno Grando; Matheus Violaro Bellini
%% Location : Telecom Paris

clear
test = 3;
channel = 3;

%% Variable parameters
Ms = [2, 8, 16];
mods = {'PSK', 'QAM', 'QAM'};
SNR_bits = {0:0.5:20, 0:0.5:30, 0:0.5:30};
Ess = [1, 6, 10];
M       = Ms(test);             % Constellation size
mod     = mods{test};           % Constellation type
SNR_bit = SNR_bits{test};       % Eb/No in dB
Es      = Ess(test);            % Constellation energy

%% Simulation parameters
Nsymb        = 100;                           % Symbols per frame
Nbits        = Nsymb * log2(M);               % Bits per frame
SNR_symbol   = SNR_bit + 10*log10(log2(M));   % Es/No in dB
No           = Es ./ 10.^(SNR_symbol/10);      % Noise power
reps         = 100;                           % Number of repetitions
scale_factor = 1e5;                           % scale factor for small value handling

%% Channel modelling
tau = [0,0.5,1,1.5,2];
A_1 = [1,0.1,0.1,0.1,0.1];
A_2 = [1,0.8,0.6,0.4,0.2];
A_3 = [1,0.8,0.8,0.8,0.8];
Ts  = 0.05e-6;
L   = 4;
m   = -L:1:L;

h1      = filtre_canal(m,A_1,tau,Ts,L);
h1_norm = h1/norm(h1);
H1      = toeplitz_matrix(h1_norm,L,Nsymb);

h2      = filtre_canal(m,A_2,tau,Ts,L);
h2_norm = h2/norm(h2);
H2      = toeplitz_matrix(h2_norm,L,Nsymb);

h3      = filtre_canal(m,A_3,tau,Ts,L);
h3_norm = h3/norm(h3);
H3      = toeplitz_matrix(h3_norm,L,Nsymb);

Hs = {H1,H2,H3};

%% Simulation
H       = Hs{channel};                      % Channel
BER     = zeros(3,length(SNR_bit));         % Bit Error Rate

for i=1:length(SNR_bit)
  for j=1:reps
    bits = randi([0,1],1,Nbits);
    symbols = bits2symbols(bits,mod,M);
    noise = sqrt(No(i)/2)*(randn(Nsymb,1) + 1i*randn(Nsymb,1));
    
    % Channels
    Z = H*symbols + noise;
    
    % Detection
    symbols_est_thres = threshold_detector(Z,mod,M);
    symbols_est_zf    = zero_force_equalizer(Z,mod,M,H);
    symbols_est_dfe   = decision_feedback_equalizer(Z,mod,M,H);
    bits_est_thres    = symbols2bits(symbols_est_thres,mod,M);
    bits_est_zf       = symbols2bits(symbols_est_zf,mod,M);
    bits_est_dfe      = symbols2bits(symbols_est_dfe,mod,M);
    
    % Calculate BER
    BER(1,i) = BER(1,i) + (1 - sum(bits_est_thres == bits)/Nbits) * scale_factor;
    BER(2,i) = BER(2,i) + (1 - sum(bits_est_zf == bits)/Nbits) * scale_factor;
    BER(3,i) = BER(3,i) + (1 - sum(bits_est_dfe == bits)/Nbits) * scale_factor;
  end
  BER(:,i) = BER(:,i)/reps;
end

%% Plot
fig = figure;
hold on
grid on

semilogy(SNR_bit, BER(1,:), 'r-o')
semilogy(SNR_bit, BER(2,:), 'g-o')
semilogy(SNR_bit, BER(3,:), 'b-o')
xlabel("Eb/No (in dB)")
ylabel("BER")
title("BER vs Eb/No for channel " + string(channel) + " and " + string(M) + "-" + string(mod) + " modulation")
legend('Threshold detector','Zero-forcing equalizer','Decision-feedback equalizer')
set(gca, 'YScale', 'log')

% Scale Y values to account for `scale_factor`
yticks = get(gca, 'YTick');                          % Get original Y-axis tick values
yticklabels(compose('%.1e', yticks / scale_factor))  % Divide by `scale_factor` for display

filename = sprintf('./plots/equalizer_H%d_%d%s.fig', channel,M,mod);
savefig(fig,filename)
hold off

%% 
%% Plot the performance of the BCH code in different channels
%%
%% Author : Pedro Antonio Bruno Grando; Matheus Violaro Bellini
%% Location : Telecom Paris

clear
channel = 3;   

%% Variable parameters
M       = 2;             % Constellation size
mod     = 'PSK';         % Constellation type
SNR_bit = 0:1:10;        % Eb/No in dB

%% Code parameters
code_t1 = Code(1);                                           % BCH code with error correction capacity t=1
code_t2 = Code(2);                                           % BCH code with error correction capacity t=2
K1 = code_t1.size - length(code_t1.g) + 1;                   % Number of information bits t=1
R1 = K1 / code_t1.size;                                      % Code rate
K2 = code_t2.size - length(code_t2.g) + 1;                   % Number of information bits t=2
R2 = K2 / code_t2.size;                                      % Code rate

%% Simulation parameters
Ncodewords    = 10 * log2(M);                  % Number of codewords
Nbits         = Ncodewords * code_t1.size;     % Bits per frame
Nsymb         = Nbits / log2(M);               % Symbols per frame
SNR_symbol    = SNR_bit + 10*log10(log2(M));   % Es/No in dB
SNR_symbol_t1 = SNR_symbol - 10*log10(R1);     % Es/No in dB of the encoded signal (t=1)
SNR_symbol_t2 = SNR_symbol - 10*log10(R2);     % Es/No in dB of the encoded signal (t=2)
No            = 1 ./ 10.^(SNR_symbol/10);      % Noise power
No_t1         = 1 ./ 10.^(SNR_symbol_t1/10);   % Noise power (t=1)
No_t2         = 1 ./ 10.^(SNR_symbol_t2/10);   % Noise power (t=2)
reps          = 100;                           % Number of repetitions
scale_factor  = 1e4;                           % Scale factor for small value handling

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
H       = Hs{channel};                 % Channel
BER     = zeros(3,length(SNR_bit));    % Bit Error Rate
bits_t1 = zeros(1,Nbits);
bits_t2 = zeros(1,Nbits);
bits_est_dec_t1 = zeros(1,Nbits);
bits_est_dec_t2 = zeros(1,Nbits);

for i=1:length(SNR_bit)
  for j=1:reps
    bits = randi([0,1],1,Nbits);
    for k=1:Ncodewords
      bits_t1((k-1)*code_t1.size+1:k*code_t1.size) = code_t1.encode(bits((k-1)*round(R1*code_t1.size)+1:k*round(R1*code_t1.size)));
      bits_t2((k-1)*code_t2.size+1:k*code_t2.size) = code_t2.encode(bits((k-1)*round(R2*code_t2.size)+1:k*round(R2*code_t2.size)));
    end
    symbols    = bits2symbols(bits,mod,M);
    symbols_t1 = bits2symbols(bits_t1,mod,M);
    symbols_t2 = bits2symbols(bits_t2,mod,M);
    noise    = sqrt(No(i)/2)*(randn(Nsymb,1) + 1i*randn(Nsymb,1));
    noise_t1 = sqrt(No_t1(i)/2)*(randn(Nsymb,1) + 1i*randn(Nsymb,1));
    noise_t2 = sqrt(No_t2(i)/2)*(randn(Nsymb,1) + 1i*randn(Nsymb,1));
    
    % Channels
    Z = H*symbols + noise;
    Z_t1 = H*symbols_t1 + noise_t1;
    Z_t2 = H*symbols_t2 + noise_t2;
    
    % Detection
    symbols_est       = threshold_detector(Z,mod,M);
    symbols_est_t1    = threshold_detector(Z_t1,mod,M);
    symbols_est_t2    = threshold_detector(Z_t2,mod,M);
    bits_est          = symbols2bits(symbols_est,mod,M);
    bits_est_t1       = symbols2bits(symbols_est_t1,mod,M);
    bits_est_t2       = symbols2bits(symbols_est_t2,mod,M);

    % Decode
    for k=1:Ncodewords
      bits_est_dec_t1((k-1)*K1+1:k*round(R1*code_t1.size)) = code_t1.decode(bits_est_t1((k-1)*code_t1.size+1:k*code_t1.size));
      bits_est_dec_t2((k-1)*K2+1:k*round(R2*code_t2.size)) = code_t2.decode(bits_est_t2((k-1)*code_t2.size+1:k*code_t2.size));
    end
    
    % Calculate BER
    info1 = 1:Ncodewords*K1;
    info2 = 1:Ncodewords*K2;
    BER(1,i) = BER(1,i) + (1 - sum(bits_est == bits)/Nbits) * scale_factor;
    BER(2,i) = BER(2,i) + (1 - sum(bits_est_dec_t1(info1) == bits(info1))/length(info1)) * scale_factor;
    BER(3,i) = BER(3,i) + (1 - sum(bits_est_dec_t2(info2) == bits(info2))/length(info2)) * scale_factor;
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
title("BCH Code transmission bit-error-rate with BPSK modulation in channel " + channel)
legend('No encoding','BCH encoding (t=1)', 'BCH encoding (t=2)')
set(gca, 'YScale', 'log')

% Scale Y values to account for `scale_factor`
yticks = get(gca, 'YTick');                          % Get original Y-axis tick values
yticklabels(compose('%.1e', yticks / scale_factor))  % Divide by `scale_factor` for display

%filename = sprintf('./plots/bch_H%d.fig', channel);
%savefig(fig,filename)
hold off

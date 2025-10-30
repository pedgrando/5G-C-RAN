%% 
%% Plot the throughtput of the ARQ scheme in diverse transmission conditions
%%
%% Author : Pedro Antonio Bruno Grando; Matheus Violaro Bellini
%% Location : Telecom Paris

clear
test1 = 5;
test2 = 6;

%% Code parameters
code_t2 = Code(2);                           % BCH code with error correction capacity t=2
K2 = code_t2.size - length(code_t2.g) + 1;   % Number of information bits
R2 = K2 / code_t2.size;                      % Code rate

%% Simulation parameters
mod     = {'PSK', 'PSK', 'QAM', 'QAM', 'QAM', 'QAM'};   % Constellation type
M       = [2, 2, 8, 8, 16, 16];                         % Constellation sizen parameters
useCode = [true, false, true, false, true, false];      % Use BCH code
SNR_sym = 0:20;                                         % Es/No in dB
No      = 1 ./ 10.^(SNR_sym/10);                        % Noise power
Ninfo   = K2*4*3;                                       % Number of information bits per frame
reps    = 100;                                          % Number of repetitions

%% Channel modelling
tau = [0];        % Delay
A_0 = [1];        % Attenuation
Ts  = 0.05e-6;    % Sampling period
L   = 2;          % Length of the impulse response
m   = -L:1:L;     % Time vector

h0 = filtre_canal(m,A_0,tau,Ts,L);
h0_norm = h0/norm(h0);

%% Simulation
throughput = zeros(length(M), length(SNR_sym));         % Throughput

for i=1:length(M)
%for i=test1:test2

  % Current setting
  M_curr   = M(i);
  mod_curr = mod{i};
  isCoded  = useCode(i);

  if isCoded
    R = R2;
  else
    R = 1;
  end

  Nsymb = round((Ninfo / R) / log2(M_curr));  % Number of symbols per frame
  H = toeplitz_matrix(h0_norm,L,Nsymb);

  % Simulate for current setting
  for j=1:length(SNR_sym)
    tran_bits_count = 0;   % Number of transmitted information bits
    use_channel_count = 0; % Number of times the channel was used
    
    for k=1:reps
      
      % Generate signal
      bits = randi([0,1],1,Ninfo);
      noise = sqrt(No(j)/2)*(randn(Nsymb,1) + 1i*randn(Nsymb,1));
      bits_tx = zeros(1, round(Ninfo/R));
      bits_est = zeros(1, Ninfo);
      if isCoded
        for c=1:round(Ninfo/K2)
            bits_tx((c-1)*code_t2.size+1:c*code_t2.size) = code_t2.encode(bits((c-1)*K2+1:c*K2));
        end
      else
        bits_tx = bits;
      end
      symbols = bits2symbols(bits_tx,mod_curr,M_curr);

      % Channel
      Z = H*symbols + noise;

      % Detection
      symbols_est = threshold_detector(Z,mod_curr,M_curr);
      bits_rx = symbols2bits(symbols_est,mod_curr,M_curr);

      if isCoded
        for c=1:round(Ninfo/K2)
          bits_est((c-1)*K2+1:c*K2) = code_t2.decode(bits_rx((c-1)*code_t2.size+1:c*code_t2.size));
        end
      else
         bits_est = bits_rx;
      end

      frame_ok = all(bits_est == bits);
      symbol_count = Nsymb;

      % Retransmission if necessary
      if ~frame_ok
        noise = sqrt(No(j)/2)*(randn(Nsymb,1) + 1i*randn(Nsymb,1));
        Z = H*symbols + noise;
        symbols_est = threshold_detector(Z,mod_curr,M_curr);
        bits_rx = symbols2bits(symbols_est,mod_curr,M_curr);
        
        if isCoded
            for c=1:round(Ninfo/K2)
                bits_est((c-1)*K2+1:c*K2) = code_t2.decode(bits_rx((c-1)*code_t2.size+1:c*code_t2.size));
            end
        else
            bits_est = bits_rx;
        end

        frame_ok = all(bits_est == bits);
        symbol_count = 2*Nsymb;
      end
      
      % Update statistics
      if frame_ok
        tran_bits_count = tran_bits_count + Ninfo;
      end
      use_channel_count = use_channel_count + symbol_count;

    end

    throughput(i,j) = tran_bits_count / use_channel_count;

  end
end

%% Plot
fig = figure;
hold on
grid on

labels = {
  'BPSK+BCH',
  'BPSK',
  '8-QAM+BCH',
  '8-QAM',
  '16-QAM+BCH',
  '16-QAM'
};

inter_p = 100;
through_dense = zeros(3,inter_p); 
SNR_dense = linspace(min(SNR_sym), max(SNR_sym), inter_p);
for i = 1:length(M)
    through_dense(i,:) = interp1(SNR_sym, throughput(i,:), SNR_dense, 'pchip');    
end

for i=1:length(M)
%for i=test1:test2
  plot(SNR_dense, through_dense(i,:), 'DisplayName', labels{i});
end
xlabel('E_s/N_0 (dB)')
ylabel('Throughput (info bits per channel use)')
title('Throughput vs E_s/N_0 with ARQ (1 max retransmission)')
legend('Location','best')

filename = sprintf('./plots/arq_throughput.fig');
savefig(fig,filename)
hold off

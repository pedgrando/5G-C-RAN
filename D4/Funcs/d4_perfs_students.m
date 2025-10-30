%% [rej,Kmax] = d4_perfs(mode,rx)


%% Rejection rate for deliverable D4
%%
%% mode = selected data rate for all the users ('40k','400k','4M','40M')
%% rx = selected receiver for all the users ('zf','dfe')
  
%% rej = rejection rate versus K (number of users) 
%% Kmax = number of users 

%% Location : Telecom Paris
% Author : Philippe Ciblat <ciblat@telecom-paris.fr>
%% Date   : 09/06/2023



function [K,rej] = d4_perfs(mode,rx)

%% Simulation parameters
Ts=1/(20e6);                           % symbol period (30 MHz BW + roll-off 0.5)
MC=1000;                               % number of Monte-Carlo simulations
Fmax = 1e-2;                           % maximum FER acceptable
Dmax = 2000;                           % cell square side
Pmax = 20;                             % maximum emitted power in dBm
B = 30e6; 			                   % bandwidth in Hz
f0 = 2.4e9; 			               % carrier frequency in Hz
c = 3e8; 			                   % speed of light (m/s)
lambda = c/f0; 			               % wavelength in m
N0 = -174; 			                   % noise PSD in dBm/Hz
N0_total = N0 + 10*log10(B); 	       % total noise power in dBm

%% Mode selection
if(strcmp(mode,'40k')==1) 
R=40*10^(3); 
Kmax=2000; 
end;

if(strcmp(mode,'400k')==1) 
R=400*10^(3); 
Kmax=200; 
end;

if(strcmp(mode,'4M')==1) 
R=4*10^(6); 
Kmax=20;
end;

if(strcmp(mode,'40M')==1) 
R=40*10^(6);
Kmax=2; 
end;

%% BER/FER Lookup tables 
if(strcmp(rx,'zf')==1)
SNR_min_bpsk  = [9 13.5 20.8]; % minimum Es/N0 for each channel (3-length vector);
SNR_min_8qam  = [17.3 21.5 29.5]; % minimum Es/N0 for each channel (3-length vector);
SNR_min_16qam = [21.5 25.5 33]; % minimum Es/N0 for each channel (3-length vector);
end;

if(strcmp(rx,'dfe')==1)
SNR_min_bpsk  = [9 10.5 13.5]; %minimum Es/N0 for each channel (3-length vector);
SNR_min_8qam  = [16.3 19.2 21.8]; %minimum Es/N0 for each channel (3-length vector);
SNR_min_16qam = [20.5 22.5 25]; %minimum Es/N0 for each channel (3-length vector);
end;
  
%% Simulation

K=[1:(floor(Kmax/10)+1):Kmax];
rej=zeros(1,length(K));


for kk=1:length(K)
	aux=0;

	for mm=1:MC
		xx= (rand(K(kk),1)-1/2)*Dmax; % uniformly-distributed x-axis in a square of semi-length 1 (K(kk) length vector);
		yy= (rand(K(kk),1)-1/2)*Dmax; % uniformly-distributed y-axis in a square of semi-length 1 (K(kk) length vector);

		d2=xx.^2+yy.^2;%% square-distance from the origin 

		% Friss path loss
		a2=min(1, ((lambda./(4*pi)).^2)./d2);% square magnitude attenuation in Friis equation  
		a2_dB=10*log10(a2);
		
		% SNR max at receiver (from TX Pmax)
		SNR_rx_max=Pmax - N0_total + a2_dB;

		% Choose modulation depending on R
		SNR_min=SNR_min_16qam; 		% ZF or DFE/16QAM: channel 1, channel 2, channel 3
		if(R*Ts*K(kk)<3)  
			SNR_min=SNR_min_8qam;
		end                    		% ZF or DFE/8QAM: channel 1, channel 2, channel 3
		if(R*Ts*K(kk)<1) 
			SNR_min=SNR_min_bpsk; 
		end 				% ZF or DFE/BPSK: channel 1, channel 2, channel 3
  
		SNR_rx_min=SNR_min(randi(3,K(kk),1));

		aux = aux + length((find(sign(SNR_rx_min-SNR_rx_max)+1)/2));
        %aux = aux + sum(sum( SNR_rx_min > SNR_rx_max ));

    end


	rej(kk)= aux./(K(kk)*MC);

end

rej = rej ./ K;

%% Channel display
%plot(K, rej, 'r--', 'LineWidth',2);
%xlabel('Number of users K');
%ylabel('Rejection rate');
%grid on;
%title(sprintf('Rejection rate vs K, mode=%s, rx=%s', mode, rx));
%ylim([0 1]);
end

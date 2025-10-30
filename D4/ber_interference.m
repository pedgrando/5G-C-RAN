
%% Simulation parameters
Ts=1/(20e6);                           % symbol period (30 MHz BW + roll-off 0.5)
MC=10000;                               % number of Monte-Carlo simulations
Dmax = 2000;                           % cell square side
Pmax = 20;                             % maximum emitted power in dBm
B = 30e6; 			                   % bandwidth in Hz
f0 = 2.4e9; 			               % carrier frequency in Hz
c = 3e8; 			                   % speed of light (m/s)
lambda = c/f0; 			               % wavelength in m
N0 = -174; 			                   % noise PSD in dBm/Hz
N0_total = N0 + 10*log10(B); 	       % total noise power in dBm
N0_total_lin = 10^(N0_total/10);

%% Simulation

P=[0:Pmax];
Plin = 10.^(P./10); 
ber_with_interference=zeros(1,length(P));
ber_no_interference=zeros(1,length(P));


for kk=1:length(P)
	BER_with_interference=0;
    BER_no_interference=0;

	for mm=1:MC
		xx= (rand()-1/2)*Dmax; % uniformly-distributed x-axis in a square of semi-length 1 (K(kk) length vector);
		yy= (rand()-1/2)*Dmax; % uniformly-distributed y-axis in a square of semi-length 1 (K(kk) length vector);
		d2= max(xx.^2+yy.^2,1) %% square-distance from the origin 

        xx_side_station1= Dmax + (rand()-1/2)*Dmax; % uniformly-distributed x-axis in a square of semi-length 1 (K(kk) length vector);
		yy_side_station1= (rand()-1/2)*Dmax; % uniformly-distributed y-axis in a square of semi-length 1 (K(kk) length vector);
		d2_side_station1=max(xx_side_station1.^2+yy_side_station1.^2,1);%% square-distance from the origin

        xx_side_station2= -Dmax + (rand()-1/2)*Dmax; 
		yy_side_station2= (rand()-1/2)*Dmax; % uniformly-distributed y-axis in a square of semi-length 1 (K(kk) length vector);
		d2_side_station2=max(xx_side_station2.^2+yy_side_station2.^2,1);%% square-distance from the origin

		% Friss path loss
		a2=min(1, ((lambda./(4*pi)).^2)./d2);% square magnitude attenuation in Friis equation  
        a2_side_station1=min(1, ((lambda./(4*pi)).^2)./d2_side_station1);% square magnitude attenuation in Friis equation  
        a2_side_station2=min(1, ((lambda./(4*pi)).^2)./d2_side_station2);% square magnitude attenuation in Friis equation  
		
		% SNR at receiver, considering side stations as noise
		interference_power = Plin(kk)*(a2_side_station1 + a2_side_station2);
        SNR_rx=(Plin(kk)*a2)/(interference_power + N0_total_lin);

        % SNR without interference
        SNR_rx_no_interference = (Plin(kk)*a2)./N0_total_lin;
        
        % Accumulate BER
        BER_with_interference = BER_with_interference + (1/2)*erfc(sqrt(SNR_rx));
        BER_no_interference = BER_no_interference + (1/2)*erfc(sqrt(SNR_rx_no_interference));


    end

ber_with_interference(kk) = BER_with_interference./MC;
ber_no_interference(kk) = BER_no_interference./MC;

% Theoretical interference-limited BER (approx)
% ber_floor = mean(0.5*erfc(sqrt(a2./(a2_left + a2_right))));

end

%% Channel display
clf;
semilogy(P, ber_no_interference, 'r--x', 'LineWidth',2);
hold on;
semilogy(P, ber_with_interference, 'b*-', 'LineWidth',2);
xlabel('Emitted power');a2_side_station2_dB=10*log10(a2_side_station1);
ylabel('BER');
legend('Signal alone', 'Signal with interferers');
grid on;
title(sprintf('BER in a multi-cell system vs Power'));
%ylim([0 1]);

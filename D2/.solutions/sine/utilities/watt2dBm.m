function [dBm] = watt2dBm(watt)
% watt2dBm description
%
% Syntax:
%	[dBm] = watt2dBm(watt)
%
% Inputs:
%	watt
%
% Outputs:
%	[dBm]
%
% Example:
%	
%
% See also:
%	
%
% Germain PHAM, C2S Telecom Paris, 2023

dBm = 10*log10(watt/1e-3);


end
function [watt] = dBm2watt(dBm)
% dBm2watt description
%
% Syntax:
%	[watt] = dBm2watt(dBm)
%
% Inputs:
%	dBm
%
% Outputs:
%	[watt]
%
% Example:
%	
%
% See also:
%	
%
% Germain PHAM, C2S Telecom Paris, 2023

% PdBm = 10*log10(Pwatt/1e-3);

watt = 1e-3*10.^(dBm/10);



end
function [Vrms] = watt2Vrms(watt,Z0)
% watt2Vrms description
%
% Syntax:
%	[Vrms] = watt2Vrms(watt)
%
% Inputs:
%	watt
%
% Outputs:
%	[Vrms]
%
% Example:
%	
%
% See also:
%	
%
% Germain PHAM, C2S Telecom Paris, 2023

% Pavg = Vrms^2/Z0;

Vrms = sqrt(watt*Z0);


end
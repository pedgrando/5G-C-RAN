function lenY = computeOutputSize(ipLen, opt)
% COMPUTEOUTPUTSIZE is a function for computing the size of resampled input.
% The inputs to this function should be compile time constant or upper-bounded for output size
% to be fixed and for resample to work with DMA turned off.
% This function is for internal use only. It may be removed in the future.
%
% OUTPUT
% lenY: Length of resample output corresponding to input size of ipLen

%   Copyright 2023 The MathWorks, Inc.
%
%#codegen

lenY = ceil(ipLen*opt.p/opt.q);  % output length
% lenY = floor((ipLen-1)*opt.p/opt.q+1);  <-- alternately, to prevent "running-off" the
%                                data (extrapolation)
end

% LocalWords:  ip

% Germain PHAM, 18 octobre 2024 This function is a copy of the original function
% from the MathWorks in
% /usr/local/MATLAB/R2024a/toolbox/signal/signal/+signal/+internal/+resample/computeOutputSize.m
% It is used internally by the resample function (uniformResampleKernel). The
% function is extracted here for educational purposes only. Please do not
% distribute without permission from MathWorks.

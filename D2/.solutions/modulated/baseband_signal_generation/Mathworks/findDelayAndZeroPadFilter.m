function obj = findDelayAndZeroPadFilter(obj)
    % FINDDELAYANDZEROPADFILTER is a function for finding group delay and zero-
    % padding the anti-aliasing FIR filter so that the output of the RESAMPLE
    % function is exactly ceil(Lx*p/q). This function is for internal use only.
    % It may be removed in the future.
    %
    % SETS:
    % filterWithPadding : FIR filter with zero padding
    % filterDelay       : num. samples removed for delay of linear phase filter.

    L = length(obj.filter);
    Lhalf = (L-1)/2;

    % Need to delay output so that downsampling by q hits center tap of filter.
    nZeroBegin = floor(obj.q-mod(Lhalf,obj.q));

    Lhalf = Lhalf + nZeroBegin;
    % Number of samples removed from beginning of output sequence
    % to compensate for delay of linear phase filter:
    obj.filterDelay = floor(ceil(Lhalf)/obj.q);

    % Has to be performed after computing filter delay
    % Need to zero-pad so output length is exactly ceil(Lx*p/q).
    nZeroEnd = obj.computeZeroPadLength(L+nZeroBegin);

    h = zeros(nZeroBegin+L+nZeroEnd,1,"like",obj.filter);
    h(nZeroBegin+(1:L)) = obj.filter;

    obj.filterWithPadding = h;
end

% Germain PHAM, 18 octobre 2024 This function is a copy of the original function
% from the MathWorks in
% /usr/local/MATLAB/R2024a/toolbox/signal/signal/+signal/+internal/+resample/ResampleParser.m
% It is used internally by the resample function. The function is extracted here
% for educational purposes only. Please do not distribute without permission
% from MathWorks.

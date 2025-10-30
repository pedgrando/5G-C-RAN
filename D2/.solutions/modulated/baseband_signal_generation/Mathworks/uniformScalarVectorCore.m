function y = uniformScalarVectorCore(x, h, p, q, yLen, delay)
% UNIFORMSCALARVECTORCORE function is one of the core kernel of resample.
% The function performs resample of vectors or scalars using the filter h.
% Function assumes that the input is always a column vector or scalar.
% This function is for internal use only. It may be removed in the future.
%
% OUTPUT:
% y : vector output of resample in column vector format

%   Copyright 2023 The MathWorks, Inc.
%
%#codegen

if isscalar(x)
    % Upfirdn outputs a row vector when input is a scalar.
    yRow = upfirdn(x,h,p,q);
    yOut = reshape(yRow, length(yRow), 1);
else
    assert(size(x,1) > 1); %<HINT>
    yOut = upfirdn(x,h,p,q);
end
indV = reshape(delay+(1:yLen), yLen, 1);
y = yOut(indV);
end


% Germain PHAM, 18 octobre 2024 This function is a copy of the original function
% from the MathWorks in
% /usr/local/MATLAB/R2024a/toolbox/signal/signal/+signal/+internal/+resample/uniformScalarVectorCore.m
% It is used internally by the resample function. The function is extracted here
% for educational purposes only. Please do not distribute without permission
% from MathWorks.



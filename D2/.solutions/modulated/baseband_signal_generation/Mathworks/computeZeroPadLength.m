function nZeroEnd = computeZeroPadLength(obj,lenH)
    % COMPUTEZEROPADLENGTH computes the zero padding at the end of the filter
    nZeroEnd = 0;
    q1 = obj.q;
    p1 = obj.p;
    if obj.isUniform
        if obj.isTimeTable
            Lx = length(obj.timeVec);
        else
            % Works for vector x as well as at this point x is a column vector.
            Lx = size(obj.x, 1);
        end
    else
        Lx = length(obj.timeGrid);
    end
    delay = obj.filterDelay;

    while ceil( ((Lx-1)*p1+lenH+nZeroEnd )/q1) - delay < ceil(Lx*p1/q1)
        nZeroEnd = nZeroEnd+1;
    end
end

% Germain PHAM, 18 octobre 2024 This function is a copy of the original function
% from the MathWorks in
% /usr/local/MATLAB/R2024a/toolbox/signal/signal/+signal/+internal/+resample/ResampleParser.m
% It is used internally by the resample function. The function is extracted here
% for educational purposes only. Please do not distribute without permission
% from MathWorks.
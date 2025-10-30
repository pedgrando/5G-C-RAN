function BER = FERtoBER(FER, n, M)
    %FERTOBER Given the FER for a channel, calculate its BER
    %   FER: Frame Error Rate
    %   n:   number of bits in frame
    %   M:   constellation size
    bitspersymb = log2(M);
    BER = (1 - nthroot((1-FER),n)) ./ bitspersymb;
end
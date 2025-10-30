function FER = BERtoFER(BER,n,M)
    %BERTOFER Given the BER for a channel, calculate its FER
    %   BER: Bit Error Rate
    %   n:   number of bits in frame
    %   M:   constellation size
    bitspersymb = log2(M);
    FER = 1 - (1 - BER.*bitspersymb)^n;
end
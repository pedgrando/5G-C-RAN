m = [1 0 0 1 1 0 1 1 1 0 1];


bch = Code(1);
disp('1 error t = 1');
syndrome_calculator(bch);
c = bch.encode(m)
c_rcv = c;
c_rcv(6) = 0
m_og = bch.decode(c)
m_rcv = bch.decode(c_rcv)
if (m_og == m_rcv)
    disp('Success');
else
    disp('Fail');
end

disp('2 errors t = 1');
c = bch.encode(m)
c_rcv = c;
c_rcv(6) = 0;
c_rcv(9) = 0
m_og = bch.decode(c)
m_rcv = bch.decode(c_rcv)
if (m_og == m_rcv)
    disp('Success');
else
    disp('Fail');
end

bch = Code(2);
disp('1 error t = 2');
syndrome_calculator(bch);
c = bch.encode(m)
c_rcv = c;
c_rcv(14) = 0
m_og = bch.decode(c)
m_rcv = bch.decode(c_rcv)
if (m_og == m_rcv)
    disp('Success');
else
    disp('Fail');
end

disp('2 errors t = 2');
syndrome_calculator(bch);
c = bch.encode(m)
c_rcv = c;
c_rcv(14) = 0;
c_rcv(11) = 0
m_og = bch.decode(c)
m_rcv = bch.decode(c_rcv)
if (m_og == m_rcv)
    disp('Success');
else
    disp('Fail');
end

disp('3 errors t = 2');
syndrome_calculator(bch);
c = bch.encode(m)
c_rcv = c;
c_rcv(14) = 0;
c_rcv(11) = 0;
c_rcv(9) = 0
m_og = bch.decode(c)
m_rcv = bch.decode(c_rcv)
if (m_og == m_rcv)
    disp('Success');
else
    disp('Fail');
end

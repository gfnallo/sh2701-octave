function s = iapws97(n1, v1, n2, v2)
% IAPWS97  Water and steam properties (IAPWS-IF97).
%
%   s = iapws97('P', 7, 'T', 549)     pressure and temperature
%   s = iapws97('P', 7, 'x', 0)       saturated liquid (x = 0) or steam (x = 1)
%   s = iapws97('T', 559, 'x', 0.2)   two-phase mixture
%   s = iapws97('P', 7, 'h', 1400)    pressure and enthalpy
%
%   Input:   P in MPa, T in K, h in kJ/kg, x = steam quality from 0 to 1
%   Output:  s.P MPa      s.T K        s.x -         s.h kJ/kg   s.s kJ/kgK
%            s.v m3/kg    s.rho kg/m3  s.cp kJ/kgK   s.mu Pa s   s.k W/mK
%            s.sigma N/m (saturation only)
%
%   For 0 < x < 1, cp, mu and k are NaN: use x = 0 and x = 1 instead.
%   Valid from 273.15 K to 1073.15 K and up to 100 MPa. Not covered: the region
%   around the critical point (saturation above 16.52 MPa / 623.15 K).
%
%   Adapted for SH2701 from the Python package iapws 1.5.5 (GPL v3).
  if nargin ~= 4
    error('iapws97: give two properties, for example iapws97(''P'', 7, ''x'', 0)');
  end
  if ~(isscalar(v1) && isscalar(v2) && isreal(v1) && isreal(v2))
    error('iapws97: values must be single real numbers');
  end
  in = struct(n1, v1, n2, v2);
  if isfield(in,'P') && isfield(in,'T')
    s = single_phase(in.T, in.P);
  elseif isfield(in,'x') && isfield(in,'P')
    s = saturation(t_sat(in.P), in.P, in.x);
  elseif isfield(in,'x') && isfield(in,'T')
    s = saturation(in.T, p_sat(in.T), in.x);
  elseif isfield(in,'P') && isfield(in,'h')
    s = from_ph(in.P, in.h);
  else
    error('iapws97: use one of the pairs P-T, P-x, T-x or P-h');
  end
end

function s = from_ph(P, h)
  if P <= 0 || P > 100, error('iapws97: P must be between 0 and 100 MPa'); end
  if P < 16.5291
    if P < 611.213e-6, Ts = 273.15; else, Ts = t_sat(P); end
    hf = gibbs1(Ts, P).h;  hg = gibbs2(Ts, P).h;
    if P >= 611.213e-6 && h >= hf && h <= hg
      s = saturation(Ts, P, (h - hf)/(hg - hf));  return
    elseif h < hf
      lim = [273.15, Ts];
    else
      lim = [Ts, 1073.15];
    end
  elseif h <= gibbs1(623.15, P).h
    lim = [273.15, 623.15];
  else
    lim = [t_23(P), 1073.15];
  end
  if h < gibbs1(273.15, P).h || h > gibbs2(1073.15, P).h
    error('iapws97: h is outside the valid range');
  end
  if P >= 16.5291 && h > gibbs1(623.15, P).h && h < gibbs2(lim(1), P).h
    error('iapws97: state is near the critical point, which is not covered');
  end
  if h < 2000 && lim(1) == 273.15, g = @gibbs1; else, g = @gibbs2; end
  a = lim(1);  b = lim(2);
  for i = 1:60                      % bisection: h increases with T
    T = (a + b)/2;
    if g(T, P).h < h, a = T; else, b = T; end
  end
  s = finish(g((a + b)/2, P));
end

function s = single_phase(T, P)
  if T < 273.15 || T > 1073.15, error('iapws97: T must be between 273.15 and 1073.15 K'); end
  if P <= 0 || P > 100, error('iapws97: P must be between 0 and 100 MPa'); end
  if T <= 623.15
    if P >= p_sat(T), s = finish(gibbs1(T, P)); else, s = finish(gibbs2(T, P)); end
  elseif T >= 863.15 || P <= 0.34805185628969e3 - 0.11671859879975e1*T + 0.10192970039326e-2*T^2
    s = finish(gibbs2(T, P));
  else
    error('iapws97: state is near the critical point, which is not covered');
  end
end

function s = saturation(T, P, x)
  if x < 0 || x > 1, error('iapws97: x must be between 0 and 1'); end
  if T > 623.15, error('iapws97: saturation is covered up to 16.52 MPa / 623.15 K'); end
  l = finish(gibbs1(T, P));  g = finish(gibbs2(T, P));
  if x == 0
    s = l;
  elseif x == 1
    s = g;
  else
    s = l;
    s.h = l.h + x*(g.h - l.h);  s.s = l.s + x*(g.s - l.s);
    s.v = l.v + x*(g.v - l.v);  s.rho = 1/s.v;
    s.cp = NaN;  s.mu = NaN;  s.k = NaN;
  end
  s.x = x;
  tau = 1 - T/647.096;
  s.sigma = 1e-3*235.8*tau^1.256*(1 - 0.625*tau);
end

function r = gibbs1(T, P)
  I = [0 0 0 0 0 0 0 0 1 1 1 1 1 1 2 2 2 2 2 3 3 3 4 4 4 5 8 8 21 23 29 30 31 32];
  J = [-2 -1 0 1 2 3 4 5 -9 -7 -1 0 1 3 -3 0 1 3 17 -4 0 6 -5 -2 10 -8 -11 -6 -29 -31 -38 -39 ...
       -40 -41];
  n = [0.14632971213167 -0.84548187169114 -3.756360367204 3.3855169168385 -0.95791963387872 ...
       0.15772038513228 -0.016616417199501 0.00081214629983568 0.00028319080123804 ...
       -0.00060706301565874 -0.018990068218419 -0.032529748770505 -0.021841717175414 ...
       -5.283835796993e-05 -0.00047184321073267 -0.00030001780793026 4.7661393906987e-05 ...
       -4.4141845330846e-06 -7.2694996297594e-16 -3.1679644845054e-05 -2.8270797985312e-06 ...
       -8.5205128120103e-10 -2.2425281908e-06 -6.5171222895601e-07 -1.4341729937924e-13 ...
       -4.0516996860117e-07 -1.2734301741641e-09 -1.7424871230634e-10 -6.8762131295531e-19 ...
       1.4478307828521e-20 2.6335781662795e-23 -1.1947622640071e-23 1.8228094581404e-24 ...
       -9.3537087292458e-26];
  R = 0.461526;  t = 1386/T;  p = P/16.53;  a = 7.1 - p;  b = t - 1.222;
  g   =  sum(n.*a.^I.*b.^J);
  gp  = -sum(n.*I.*a.^(I-1).*b.^J);
  gpp =  sum(n.*I.*(I-1).*a.^(I-2).*b.^J);
  gt  =  sum(n.*J.*a.^I.*b.^(J-1));
  gtt =  sum(n.*J.*(J-1).*a.^I.*b.^(J-2));
  gpt = -sum(n.*I.*J.*a.^(I-1).*b.^(J-1));
  r = state(T, P, R, t, p, g, gp, gpp, gt, gtt, gpt, 0);
end

function r = gibbs2(T, P)
  J0 = [0 1 -5 -4 -3 -2 -1 2 3];
  n0 = [-9.6927686500217 10.086655968018 -0.005608791128302 0.071452738081455 -0.40710498223928 ...
       1.4240819171444 -4.383951131945 -0.28408632460772 0.021268463753307];
  I = [1 1 1 1 1 2 2 2 2 2 3 3 3 3 3 4 4 4 5 6 6 6 7 7 7 8 8 9 10 10 10 16 16 18 20 20 20 21 22 ...
       23 24 24 24];
  J = [0 1 2 3 6 1 2 4 7 36 0 1 3 6 35 1 2 3 7 3 16 35 0 11 25 8 36 13 4 10 14 29 50 57 20 35 48 ...
       21 53 39 26 40 58];
  n = [-0.0017731742473213 -0.017834862292358 -0.045996013696365 -0.057581259083432 ...
       -0.05032527872793 -3.3032641670203e-05 -0.00018948987516315 -0.0039392777243355 ...
       -0.043797295650573 -2.6674547914087e-05 2.0481737692309e-08 4.3870667284435e-07 ...
       -3.227767723857e-05 -0.0015033924542148 -0.040668253562649 -7.8847309559367e-10 ...
       1.2790717852285e-08 4.8225372718507e-07 2.2922076337661e-06 -1.6714766451061e-11 ...
       -0.0021171472321355 -23.895741934104 -5.905956432427e-18 -1.2621808899101e-06 ...
       -0.038946842435739 1.1256211360459e-11 -8.2311340897998 1.9809712802088e-08 ...
       1.0406965210174e-19 -1.0234747095929e-13 -1.0018179379511e-09 -8.0882908646985e-11 ...
       0.10693031879409 -0.33662250574171 8.9185845355421e-25 3.0629316876232e-13 ...
       -4.2002467698208e-06 -5.9056029685639e-26 3.7826947613457e-06 -1.2768608934681e-15 ...
       7.3087610595061e-29 5.5414715350778e-17 -9.436970724121e-07];
  R = 0.461526;  t = 540/T;  p = P;  b = t - 0.5;
  g   = log(p) + sum(n0.*t.^J0) + sum(n.*p.^I.*b.^J);
  gp  = 1/p + sum(n.*I.*p.^(I-1).*b.^J);
  gpp = -1/p^2 + sum(n.*I.*(I-1).*p.^(I-2).*b.^J);
  gt  = sum(n0.*J0.*t.^(J0-1)) + sum(n.*J.*p.^I.*b.^(J-1));
  gtt = sum(n0.*J0.*(J0-1).*t.^(J0-2)) + sum(n.*J.*(J-1).*p.^I.*b.^(J-2));
  gpt = sum(n.*I.*J.*p.^(I-1).*b.^(J-1));
  r = state(T, P, R, t, p, g, gp, gpp, gt, gtt, gpt, 1);
end

function r = state(T, P, R, t, p, g, gp, gpp, gt, gtt, gpt, x)
  r = struct('P', P, 'T', T, 'x', x, 'h', t*gt*R*T, 's', R*(t*gt - g), ...
             'v', p*gp*R*T/P/1000, 'rho', NaN, 'cp', -R*t^2*gtt, ...
             'mu', NaN, 'k', NaN, 'sigma', NaN);
  r.rho = 1/r.v;
  r.cv_ = R*(-t^2*gtt + (gp - t*gpt)^2/gpp);
  r.drdp_ = -r.rho*p*gpp/gp/P;       % (d rho / d P) at constant T
end

function r = finish(r)
% Adds viscosity (IAPWS 2008) and thermal conductivity (IAPWS 2011, industrial form)
  Tr = r.T/647.096;  d = r.rho/322;
  H = [1.67752 2.20462 0.6366564 -0.241605];
  mu0 = 100*sqrt(Tr)/sum(H./Tr.^(0:3));
  I = [0 1 2 3 0 1 2 3 5 0 1 2 3 4 0 1 0 3 4 3 5];
  J = [0 0 0 0 1 1 1 1 1 2 2 2 2 2 3 3 4 4 5 6 6];
  n = [0.520094 0.850895e-1 -0.108374e1 -0.289555 0.222531 0.999115 0.188797e1 ...
       0.126613e1 0.120573 -0.281378 -0.906851 -0.772479 -0.489837 -0.257040 ...
       0.161913 0.257399 -0.325372e-1 0.698452e-1 0.872102e-2 -0.435673e-2 -0.593264e-3];
  r.mu = 1e-6*mu0*exp(d*sum((1/Tr - 1).^I.*n.*(d - 1).^J));

  k0 = sqrt(Tr)/sum([2.443221e-3 1.323095e-2 6.770357e-3 -3.454586e-3 4.096266e-4]./Tr.^(0:4));
  L = [ 1.60397357 -0.646013523  0.111443906  0.102997357  -0.0504123634  0.00609859258
        2.33771842 -2.78843778   1.53616167  -0.463045512   0.0832827019 -0.00719201245
        2.19650529 -4.54580785   3.55777244  -1.40944978    0.275418278  -0.0205938816
       -1.21051378  1.60812989  -0.621178141  0.0716373224  0             0
       -2.7203370   4.57586331  -3.18369245   1.1168348    -0.19268305    0.012913842];
  k1 = exp(d*((1/Tr - 1).^(0:4))*L*((d - 1).^(0:5))');
  if d <= 0.310559006
    a = [6.53786807199516 -5.61149954923348 3.39624167361325 -2.27492629730878 10.2631854662709 1.97815050331519];
  elseif d <= 0.776397516
    a = [6.52717759281799 -6.30816983387575 8.08379285492595 -9.82240510197603 12.1358413791395 -5.54349664571295];
  elseif d <= 1.242236025
    a = [5.35500529896124 -3.96415689925446 8.91990208918795 -12.0338729505790 9.19494865194302 -2.16866274479712];
  elseif d <= 1.863354037
    a = [1.55225959906681 0.464621290821181 8.93237374861479 -11.0321960061126 6.16780999933360 -0.965458722086812];
  else
    a = [1.11999926419994 0.595748562571649 9.88952565078920 -10.3255051147040 4.66861294457414 -0.503243546373828];
  end
  Pc = 22.064;
  dX = d*(Pc/322*r.drdp_ - 1/sum(a.*d.^(0:5))*1.5/Tr);
  y = 0.13*(max(dX, 0)/0.06)^(0.63/1.239)/0.4;
  if y < 1.2e-7
    Z = 0;
  else
    c = r.cv_/r.cp;
    Z = 2/pi/y*((1 - c)*atan(y) + c*y - (1 - exp(-1/(1/y + y^2/3/d^2))));
  end
  r.k = 1e-3*(k0*k1 + 177.8514*d*r.cp/0.46151805*Tr/r.mu*1e-6*Z);
  r = rmfield(r, {'cv_', 'drdp_'});
end

function T = t_23(P)
  T = 0.57254459862746e3 + sqrt((P - 0.13918839778870e2)/0.10192970039326e-2);
end

function P = p_sat(T)
  if T < 273.15 || T > 647.096, error('iapws97: no saturation at this temperature'); end
  n = sat_coeff();
  q = T + n(9)/(T - n(10));
  A = q^2 + n(1)*q + n(2);  B = n(3)*q^2 + n(4)*q + n(5);  C = n(6)*q^2 + n(7)*q + n(8);
  P = (2*C/(-B + sqrt(B^2 - 4*A*C)))^4;
end

function T = t_sat(P)
  if P < 611.212e-6 || P > 22.064, error('iapws97: no saturation at this pressure'); end
  n = sat_coeff();
  b = P^0.25;
  E = b^2 + n(3)*b + n(6);  F = n(1)*b^2 + n(4)*b + n(7);  G = n(2)*b^2 + n(5)*b + n(8);
  D = 2*G/(-F - sqrt(F^2 - 4*E*G));
  T = (n(10) + D - sqrt((n(10) + D)^2 - 4*(n(9) + n(10)*D)))/2;
end

function n = sat_coeff()
  n = [0.11670521452767e4 -0.72421316703206e6 -0.17073846940092e2 0.12020824702470e5 ...
       -0.32325550322333e7 0.14915108613530e2 -0.48232657361591e4 0.40511340542057e6 ...
       -0.23855557567849 0.65017534844798e3];
end

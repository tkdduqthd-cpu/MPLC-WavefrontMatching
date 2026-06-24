% [MODE] = HGmodeMFD(X,Y,mfd,m,n)
% m은 l로, n은 m으로 왜 이러는건데 그냥 똑같이 쓰지;;;;; 
function [ex] = HGmodeMFD(X,Y,mfd,l,m)

%Beam waist is MFD/2
W = mfd/2;

%Calculate HG mode
% Hermite polynomial에 들어가는 normalized position u 계산해주고
% 앞에 amplitude 계산해주기
% 64x64를 인덱스마다 저장하기
u = sqrt(2).*X./W;
G_l = HermitePoly(l,u).*exp(-u.^2./2);
u = sqrt(2).*Y./W;
G_m = HermitePoly(m,u).*exp(-u.^2./2);
ex = G_l.*G_m;

%Normalize to unit intensity
% amplitude 제곱해서 더하고 sqrt로 나눠서 amplitude normalization
ex = ex./sqrt(sum(sum(abs(ex).^2)));

%Function for calculating the Hermite polynomials
% Hermite polynomials recurrence relation
% 허밋폴리노미얼 값 계산하기, 점화식으로
function y = HermitePoly(n,x)
p(1,1)=1;
if (n>0)
    p(2,1:2)=[2 0];
    if (n>1)
        for k=2:n
            p(k+1,1:k+1)=2*[p(k,1:k) 0]-2*(k-1)*[0 0 p(k-1,1:k-1)];
        end
    end
end
p = p(end,:);

y = polyval(p,x);
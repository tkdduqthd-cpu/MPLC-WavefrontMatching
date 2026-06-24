 % 변수는 좌표배열 x, y, 날아갈 거리 dz, 중심파장 lambda
% 저장된 형태가 x[row, column]이라서 Nx Ny 순서 반대로 써주기
% 가로를 Nx, 세로를 Ny로 저장
function [H0] = transferFunctionOfFreeSpace(x,y,dz,lambda)
s = size(x);
Nx = s(2);
Ny = s(1);

%Setup your k-space co-ordinate system
% max(X)하면 X가 64x64행렬인데 그 column들마다 가장 큰 값들을 골라서 하나의
% row로 만들어줌. 그리고 max 한번 더 해서 row중에 가장 큰 값을 고름
% 그러니까 -31.5, -30.5, ... -0.5, 0.5, ... 30.5, 31.5 중에서
% max는 31.5*8um고 min은 -31.5*8um, 픽셀사이즈를 곱한값
% 그거끼리 빼서 총 길이, 물리적 길이를 구함
% 그래서 개수 Nx를 길이로 나눠서 샘플 공간주파수 fs 구하기
% fs는 샘플링 주파수, 거기에 normalized freq로 나눠서 진짜 공간주파수 v 구하기
% N 배열로 나눠줘야 픽셀마다 계산 가능
% N 배열을 0.5가 아니라 1로 빼는건 0을 만들어주기 위함, 0은 freq의 DC성분
fs = Nx/((max(max(x))-min(min(x))));
v_x =fs.*([-Nx/2:Nx/2-1]/Nx);
fs = Ny/(max(max(y))-min(min(y)));
v_y =fs.*([-Ny/2:Ny/2-1]/Ny);
[V_x V_y] = meshgrid(v_x,v_y);

disp(['size V_x: ', num2str(size(V_x))]);
disp(['size V_y: ', num2str(size(V_y))]);
disp(['size lambda: ', num2str(size(lambda))]);

%Exponent for the transfer function of free-space
% k^2 = kx^2 + ky^2 + kz^2에서 kz 구해주기
tfCoef1 = -1i.*2.*pi.*sqrt(lambda.^-2-(V_x).^2-V_y.^2);

%Transfer function of free-space for propagation distance dz
% exp(-ikz)로 위상 더해주기
% 픽셀 하나하나는 평면파로 취급해서 그냥 이렇게 더해주기
% 이 픽셀들이 다 합쳐져서 크게 보면 곡면도 생기고 구이 위상도 생
H0 = exp(tfCoef1.*dz);

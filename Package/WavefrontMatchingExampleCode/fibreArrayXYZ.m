% 이제 얘는 가우시안 0,0좌표에 있는 애만 만듦

% x,y는 1부터 210까지
% [SPOTS SPOTS_TOTAL] = fibreArrayXYZ(x,y,Z,X,Y,MFDin,lambda);

% 중심 (0,0) 기준으로 dx, dy만큼 떨어진 곳 찾기
% z만큼 이동
% SLM의 좌표 X, Y
% MFD, lambda 레이저 스펙
function [SPOTS TOTAL] = fibreArrayXYZ(dx,dy,z,X,Y,MFD,lambda)

%beam waist is half the MFD
% MFD의 절반이 빔 웨이스트
w0 = MFD./2;

%Pixel dimensions
% 이거 원래 X의 가로를 Ny로하고 세로를 Nx로 해야되는데 64x64라서 똑같음 
% 그래서 오류 없음
% dx를 보고 해당하는 가로줄의 좌표 개수, 즉 모드 개수를 modecount로 저장 210개
% s = size(X);
% Nx = s(1);
% Ny = s(2);
[rows, cols] = size(X);
modeCount = length(dx);

%the fields for all the spots
% 210x64x64인 0으로 채워진 스팟 만들기, 32비트로 줄여서
% SPOTS = zeros(modeCount,Nx,Ny,'single');
SPOTS = zeros(modeCount, rows, cols, 'single');
%Summary of the total intensity of all spots
% 64x64에 0으로 채워서 토탈 만들기, 32비트로 줄여서
% TOTAL = zeros(Nx,Ny,'single');
TOTAL = zeros(rows, cols, 'single');

%Calculate each spot
for modeIdx=1:modeCount
    x = (X-dx(modeIdx));
    y = (Y-dy(modeIdx));
    
    %CALCULATE A GAUSSIAN BEAM IN X,Y,Z
    % Rayleigh length, wave number 계산
    zr = pi.*w0.^2./lambda;
    k = 2.*pi./lambda;
    
    % Wz, z에 따라서 변하는 beam waist
    % phi, gouy phase
    % Rz, 곡률 반경
    Wz = w0.*sqrt(1+(z./zr).^2);
    phi = atan(z./zr);
    Rz = z.*(1+(zr./z).^2);

    % 곡률반경의 역수 구하는데 
    % isinf()=1이면 무한대라는 뜻
    % isnan()=1이면 NaN 숫자가 아닌 에러라는 뜻
    % |는 or이라는 뜻
    % 무한대거나 에러면 = 0으로 만들기
    % 0으로 세팅하기
    Rz_ = 1./Rz;
    Rz_(isinf(Rz_) | isnan(Rz_))=0;

    % 중심에서 해당 픽셀까지 거리의 제곱
    % 곡률반경 exp에 넣을 준비
    R2 = (x.^2+y.^2);
    Rzterm = R2.*Rz_./(2);

    % 앞에 부분 amplitude, 뒤에 부분 phase
    spot = (w0./Wz).*exp(-R2./Wz.^2).*exp(-1i.*(k.*z+k.*Rzterm-phi));
    
    %Normalize the spot to unit intensity
    % total에다가 spot의 intensity 다 칠하기, 나중에 forward 그래프 맨 처음에 들어감
    % 가우시안 빔을 제곱하고 더하고 다시 나눠서 전기장의 normalization값 찾기
    % 전기장 0나오면 그냥 넘기고 normalization
    norm = sqrt(sum(sum(sum(abs(spot).^2))));
    if (norm>0)
        spot = spot./norm;
        TOTAL=TOTAL+abs(spot).^2;
    end
    %Store the result
    % SPTOS에 spot 가우시안 전기장 저장하기
    SPOTS(modeIdx,:,:) = spot;
end

end

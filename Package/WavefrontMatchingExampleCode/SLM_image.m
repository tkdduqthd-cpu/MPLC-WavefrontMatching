clear all;

%% ========== 설정 ==========

% MFD rescale factor (WFM 코드와 동일하게)
rescaleBasisFactor = 1;

% 원본 마스크 픽셀 크기 (WFM에서 사용한 pixelSize)
% WFM 코드: pixelSize = downsample * 8e-6
downsample_used = 2;  % WFM에서 사용한 downsample 값
pixelSizeNative = downsample_used * 8e-6;

% 새 SLM 픽셀 크기
pixelSizeNew = 8e-6;

% 새 SLM 해상도
Nx = 1920;
Ny = 1080;
SLM = zeros(Nx, Ny, 'single');

% 마스크 간격 (물리적 거리)
load('MY_OPTIMIZED_MASKS.mat', 'MASKS', 'planeSpacing');
maskSpacing_pixels = 575;
maskSpacingMetres = maskSpacing_pixels * pixelSizeNew;

% 피타고라스: 높이^2 + 밑변^2 = 빗변^2
SLMtoMirror = sqrt((planeSpacing/2)^2 - (maskSpacingMetres/2)^2);

% tan(θ) = 밑변 / 높이
incidentAngle_rad = atan((maskSpacingMetres/2) / SLMtoMirror);
incidentAngle_deg = incidentAngle_rad * 180 / pi;

% 노이즈 제거 threshold
scatterThreshold = 0;

% 원본 복소 필드도 저장 (나중에 재사용 가능)
fprintf('Complex SLM field saved as SLM_HG33_complex.mat\n');

fprintf('\n========== EXPERIMENTAL SETUP ==========\n');
fprintf('SLM-Mirror distance: %.3f mm (%.2f cm)\n', ...
        SLMtoMirror*1000, SLMtoMirror*100);
fprintf('Incident angle: %.2f deg\n', incidentAngle_deg);
fprintf('Mask spacing on SLM: %.3f mm (%d pixels)\n', ...
        maskSpacingMetres*1000, maskSpacing_pixels);
fprintf('========================================\n');

%% ========== WFM 결과 로드 ==========

% 네가 WFM 코드로 생성한 MASKS 로드
load('MY_OPTIMIZED_MASKS.mat', 'MASKS');
% 또는 직접 workspace에서 가져오기:
% MASKS는 이미 workspace에 있다고 가정

s = size(MASKS);
% MASKS 크기: (planeCount, Ny_wfm, Nx_wfm)
maskCount = s(1);  % planeCount (예: 7)
nx = s(2);         % WFM에서 사용한 Ny (예: 128)
ny = s(3);         % WFM에서 사용한 Nx (예: 128)

fprintf('Loaded %d masks of size %d x %d\n', maskCount, nx, ny);
fprintf('Ideal mirror width: %3.3f mm\n', (maskCount-1) * maskSpacingMetres * 1000);

%% ========== 좌표계 설정 ==========

% 원본 마스크 좌표계 (WFM 결과)
X0 = ((1:ny) - (ny/2 + 1)) * pixelSizeNative;
Y0 = ((1:nx) - (nx/2 + 1)) * pixelSizeNative;
[X0, Y0] = meshgrid(X0, Y0);

% 새 SLM 좌표계
X1 = ((1:Nx) - (Nx/2 + 1)) * pixelSizeNew;
Y1 = ((1:Ny) - (Ny/2 + 1)) * pixelSizeNew;
[X1, Y1] = meshgrid(X1, Y1);

%% ========== 마스크 배치 ==========

for maskIdx = 1:maskCount
    
    % maskIdx번째 plane의 마스크 가져오기
    MSK0 = squeeze(MASKS(maskIdx, :, :));
    
    % 이 마스크의 중심 위치 계산 (x축으로 shift)
    dx = ((maskIdx - 0.5) - maskCount/2.0) * maskSpacingMetres;
    
    % 배경 산란광 레벨 추정
    scatterLevel = mean(mean(abs(MSK0(:, [1:4 (ny-3):ny])).^2));
    
    % Threshold 이하 영역 제거
    MSK0(abs(MSK0).^2 < scatterLevel * scatterThreshold) = 0;
    
    % 새 SLM 좌표계로 interpolation
    MSK1r = interp2(X0, Y0, real(MSK0).', X1 - dx, Y1);
    MSK1i = interp2(X0, Y0, imag(MSK0).', X1 - dx, Y1);
    MSK1 = MSK1r + 1i * MSK1i;
    
    % NaN 제거
    MSK1(isnan(MSK1)) = 0;
    
    % SLM에 누적
    SLM = SLM + MSK1.';
    
    fprintf('Mask %d/%d placed at dx = %3.3f mm\n', maskIdx, maskCount, dx*1000);
end

%% ========== 시각화 및 저장 ==========

% 진폭 분포 확인
figure(1);
imagesc(abs(SLM.'));
axis equal;
title('SLM Amplitude Distribution');
colorbar;

% 위상 → grayscale 변환 (0~255)
SLM_phase = uint8(mod(round(256 * (angle(SLM) + pi) / (2*pi)), 256));

% 위상 마스크 확인
figure(2);
imagesc(SLM_phase.');
axis equal;
colormap(gray(256));
title('SLM Phase Mask (0-255)');
colorbar;

% PNG 파일로 저장
imwrite(SLM_phase.', 'SLM_HG33.png');
fprintf('SLM image saved as SLM_HG33.png\n');

% 원본 복소 필드도 저장 (나중에 재사용 가능)
save('SLM_HG33_complex.mat', 'SLM');
fprintf('Complex SLM field saved as SLM_HG33_complex.mat\n');
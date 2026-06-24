clear all;

%% ========== 얼라인먼트 모드 선택 ==========
% 'WFM': WFM 최적화 마스크 사용
% 'Vortex': 0~2π 소용돌이 (도넛 구멍 조준기)
% 'HG': 0~π 위상 단차 (반갈죽 암흑선)

alignmentMode = 'Vortex';  % ← 여기 바꿔! 'WFM', 'Vortex', 'HG'

%% ========== 빔 크기 설정 (중요!) ==========
% 각 마스크가 차지할 영역 크기 (픽셀 단위)
beamDiameter_pixels = 256;  % ← WFM 마스크 크기와 동일하게!

%% ========== WFM 결과 로드 (기하학 정보용) ==========

if strcmp(alignmentMode, 'WFM')
    load('MY_OPTIMIZED_MASKS.mat', 'MASKS', 'planeSpacing', 'lambda', 'pixelSize');
    s = size(MASKS);
    planeCount = s(1);
    nx = s(2);
    ny = s(3);
    fprintf('Loaded %d WFM masks of size %d x %d\n', planeCount, nx, ny);
else
    % 얼라인먼트 모드는 WFM 파일에서 기하학 정보만 가져옴
    load('MY_OPTIMIZED_MASKS.mat', 'planeSpacing', 'lambda', 'pixelSize');
    planeCount = 4;  % 기본값
    fprintf('Alignment mode: %s\n', alignmentMode);
end

%% ========== 설정 ==========

% 새 SLM 픽셀 크기
pixelSizeNew = 8e-6;

% 새 SLM 해상도
Nx = 1920;
Ny = 1080;

% ========== 마스크 간격 설정 (픽셀 단위) ==========
maskSpacing_pixels = 500;  % ← 마스크 사이 간격!

% 물리적 거리로 변환
maskSpacingMetres = maskSpacing_pixels * pixelSizeNew;

% 광학계 기하학 계산
SLMtoMirror = sqrt((planeSpacing/2)^2 - (maskSpacingMetres/2)^2);
incidentAngle_rad = atan((maskSpacingMetres/2) / SLMtoMirror);
incidentAngle_deg = incidentAngle_rad * 180 / pi;

fprintf('\n========== OPTICAL GEOMETRY ==========\n');
fprintf('Mode: %s\n', alignmentMode);
fprintf('Beam diameter: %d pixels (%.2f mm)\n', beamDiameter_pixels, beamDiameter_pixels*pixelSizeNew*1000);
fprintf('Mask spacing: %d pixels = %.3f mm\n', maskSpacing_pixels, maskSpacingMetres*1000);
fprintf('Plane spacing (round-trip): %.3f mm\n', planeSpacing*1000);
fprintf('SLM-Mirror distance: %.3f mm (%.2f cm)\n', SLMtoMirror*1000, SLMtoMirror*100);
fprintf('Required incident angle: %.2f deg\n', incidentAngle_deg);
fprintf('Ideal mirror width: %.3f mm\n', (planeCount-1) * maskSpacingMetres * 1000);
fprintf('======================================\n\n');

%% ========== 좌표계 설정 ==========

% 빔 영역 좌표계 (작은 영역)
X_beam = ((1:beamDiameter_pixels) - (beamDiameter_pixels/2 + 1)) * pixelSizeNew;
Y_beam = ((1:beamDiameter_pixels) - (beamDiameter_pixels/2 + 1)) * pixelSizeNew;
[X_beam, Y_beam] = meshgrid(X_beam, Y_beam);

% 빔 영역의 반지름 (aperture 용)
R_beam = sqrt(X_beam.^2 + Y_beam.^2);
beamRadius = (beamDiameter_pixels/2) * pixelSizeNew;

% WFM 모드일 때만 원본 좌표계 필요
if strcmp(alignmentMode, 'WFM')
    downsample_used = round(pixelSize / 8e-6);
    pixelSizeNative = downsample_used * 8e-6;
    
    s = size(MASKS);
    nx = s(2);
    ny = s(3);
    
    X0 = ((1:ny) - (ny/2 + 1)) * pixelSizeNative;
    Y0 = ((1:nx) - (nx/2 + 1)) * pixelSizeNative;
    [X0, Y0] = meshgrid(X0, Y0);
    
    % 새 SLM 좌표계 (interpolation용)
    X1 = ((1:beamDiameter_pixels) - (beamDiameter_pixels/2 + 1)) * pixelSizeNew;
    Y1 = ((1:beamDiameter_pixels) - (beamDiameter_pixels/2 + 1)) * pixelSizeNew;
    [X1, Y1] = meshgrid(X1, Y1);
end

%% ========== 하나의 SLM에 4개 마스크 배치 ==========

fprintf('\n========== Generating Combined SLM Pattern ==========\n');

% 빈 SLM 초기화 (전체 영역)
SLM = zeros(Nx, Ny, 'single');

% 개별 마스크 저장용
individual_masks = cell(planeCount, 1);
mask_positions = zeros(planeCount, 4);  % [x_start, x_end, y_start, y_end]

% 4개 마스크를 옆으로 나란히 배치
for planeIdx = 1:planeCount
    
    fprintf('Processing Plane %d/%d... ', planeIdx, planeCount);
    
    %% ===== 모드별 마스크 생성 =====
    
    if strcmp(alignmentMode, 'WFM')
        %% ----- WFM 최적화 마스크 -----
        MSK0 = squeeze(MASKS(planeIdx, :, :));
        
        % 새 SLM 좌표계로 interpolation
        MSK1r = interp2(X0, Y0, real(MSK0).', X1, Y1);
        MSK1i = interp2(X0, Y0, imag(MSK0).', X1, Y1);
        field_beam = MSK1r + 1i * MSK1i;
        
        % NaN 제거
        field_beam(isnan(field_beam)) = 0;
        field_beam = field_beam.';
        
        patternName = 'WFM_Optimized';
        
    elseif strcmp(alignmentMode, 'Vortex')
        %% ----- Vortex 모드 (도넛 조준기) -----
        
        % 작은 영역에서만 패턴 생성
        theta = atan2(Y_beam.', X_beam.');
        phase_beam = theta + pi;  % 0 ~ 2π
        
        % Aperture 적용 (원형 마스크)
        aperture = (R_beam.' < beamRadius * 0.9);  % 90% 영역만 사용
        
        % 복소 필드 생성
        field_beam = exp(1i * phase_beam) .* aperture;
        
        patternName = 'Vortex';
        
    elseif strcmp(alignmentMode, 'HG')
    %% ----- HG 모드 (암흑선) -----
    
    % 작은 영역에서만 패턴 생성
    phase_beam = zeros(beamDiameter_pixels, beamDiameter_pixels);
    
    % ✅ 수정: X_beam을 transpose해서 올바른 방향으로!
    phase_beam(X_beam.' > 0) = pi;  % ← 이제 세로 암흑선!
    
    % Aperture 적용
    aperture = (R_beam.' < beamRadius * 0.9);
    
    % 복소 필드 생성
    field_beam = exp(1i * phase_beam) .* aperture;
    
    patternName = 'HG_Step';
        
    else
        error('alignmentMode must be "WFM", "Vortex", or "HG"');
    end
    
    %% ===== 마스크 위치 계산 (MPLC 스타일) =====
    
    % 중심 위치 계산 (4개를 균등하게 배치)
    dx = ((planeIdx - 0.5) - planeCount/2.0) * maskSpacing_pixels;
    
    center_x = round(Nx/2 + dx);
    center_y = round(Ny/2);
    half_size = round(beamDiameter_pixels/2);
    
    x_start = center_x - half_size + 1;
    x_end = center_x + half_size;
    y_start = center_y - half_size + 1;
    y_end = center_y + half_size;
    
    % 범위 체크
    if x_start < 1 || x_end > Nx || y_start < 1 || y_end > Ny
        warning('Plane %d is out of SLM bounds! Adjust maskSpacing_pixels.', planeIdx);
        continue;
    end
    
    %% ===== SLM에 배치 =====
    
    SLM(x_start:x_end, y_start:y_end) = field_beam;
    
    % 개별 마스크 저장
    individual_masks{planeIdx} = field_beam;
    mask_positions(planeIdx, :) = [x_start, x_end, y_start, y_end];
    
    fprintf('✓ (x=%d~%d, y=%d~%d)\n', x_start, x_end, y_start, y_end);
    
end

%% ========== 위상 → Grayscale 변환 =====

SLM_phase = uint8(mod(round(256 * (angle(SLM) + pi) / (2*pi)), 256));

%% ========== 파일 저장 ==========

fileName = sprintf('SLM_Combined_%s.png', patternName);
matFileName = sprintf('SLM_Combined_%s_complex.mat', patternName);

% PNG 파일로 저장
imwrite(SLM_phase.', fileName);
fprintf('\n✅ Saved: %s\n', fileName);

% 복소 필드 저장
save(matFileName, 'SLM', 'alignmentMode', 'planeCount');
fprintf('✅ Saved: %s\n', matFileName);

%% ========== 시각화: Phase만 크게! ==========

figure('Position', [100, 100, 900, 600]);
imagesc(SLM_phase.');
axis equal tight;
colormap(gray(256));
title(sprintf('🎯 SLM Phase Mask (0-255) - %s Mode', alignmentMode), 'FontSize', 18, 'FontWeight', 'bold');
colorbar('FontSize', 14);
xlabel('X (pixels)', 'FontSize', 16);
ylabel('Y (pixels)', 'FontSize', 16);
set(gca, 'FontSize', 14);

%% ========== 실험 세팅 정보 출력 ==========

fprintf('\n========== EXPERIMENTAL SETUP ==========\n');
fprintf('Mode: %s\n', alignmentMode);
fprintf('Total planes: %d (all on ONE SLM)\n', planeCount);
fprintf('Beam diameter: %d pixels (%.2f mm)\n', beamDiameter_pixels, beamDiameter_pixels*pixelSizeNew*1000);
fprintf('Mask spacing: %d pixels (%.2f mm)\n', maskSpacing_pixels, maskSpacingMetres*1000);
fprintf('SLM-Mirror distance: %.3f mm (%.2f cm)\n', SLMtoMirror*1000, SLMtoMirror*100);
fprintf('Incident angle: %.2f deg\n', incidentAngle_deg);
fprintf('Ideal mirror width: %.3f mm\n', (planeCount-1) * maskSpacingMetres * 1000);
fprintf('\nGenerated file:\n');
fprintf('  - %s (LOAD THIS TO SLM!)\n', fileName);
fprintf('  - %s\n', matFileName);
fprintf('========================================\n');

%% ========== 사용 가이드 ==========

fprintf('\n========== ALIGNMENT GUIDE ==========\n');
if strcmp(alignmentMode, 'Vortex')
    fprintf('🎯 VORTEX MODE (Donut Beam)\n');
    fprintf('1. Load %s to SLM\n', fileName);
    fprintf('2. Beam hits 4 masks sequentially via mirrors\n');
    fprintf('3. Each reflection creates a donut beam\n');
    fprintf('4. Align dark centers to mask centers\n');
    fprintf('5. Perfect alignment = 4 perfect dark spots\n');
elseif strcmp(alignmentMode, 'HG')
    fprintf('🎯 HG MODE (Dark Line)\n');
    fprintf('1. Load %s to SLM\n', fileName);
    fprintf('2. Beam hits 4 masks sequentially via mirrors\n');
    fprintf('3. Each reflection creates two-lobe beam\n');
    fprintf('4. Rotate mirrors to make dark lines horizontal\n');
    fprintf('5. Perfect alignment = 4 horizontal dark lines\n');
elseif strcmp(alignmentMode, 'WFM')
    fprintf('🎯 WFM MODE (Optimized Masks)\n');
    fprintf('1. Load %s to SLM\n', fileName);
    fprintf('2. Beam hits 4 masks sequentially via mirrors\n');
    fprintf('3. Observe HG33 mode at output\n');
    fprintf('4. Optimize coupling efficiency\n');
end
fprintf('=====================================\n');

%% ========================================
%% 🎯 개별 Plane SLM 이미지 생성 (배경 회색)
%% ========================================

fprintf('\n🎨 개별 Plane 이미지 생성 중...\n');

% 각 Plane별로 SLM 이미지 생성
for planeIdx = 1:planeCount
    
    fprintf('Processing Plane %d/%d... ', planeIdx, planeCount);
    
    % 빈 SLM 생성 (배경 검정)
    SLM_single = zeros(Nx, Ny, 'single');
    
    % ===== 기존 코드와 동일한 위치 계산 =====
    dx = ((planeIdx - 0.5) - planeCount/2.0) * maskSpacing_pixels;
    
    center_x = round(Nx/2 + dx);
    center_y = round(Ny/2);
    half_size = round(beamDiameter_pixels/2);
    
    x_start = center_x - half_size + 1;
    x_end = center_x + half_size;
    y_start = center_y - half_size + 1;
    y_end = center_y + half_size;
    
    % 범위 체크
    if x_start < 1 || x_end > Nx || y_start < 1 || y_end > Ny
        warning('Plane %d is out of bounds!', planeIdx);
        continue;
    end
    
    % ===== 해당 영역에 패턴 삽입 =====
    SLM_single(x_start:x_end, y_start:y_end) = field_beam;
    
    % ===== 위상 변환 (배경 회색 128) =====
    % 복소수 필드가 있는 영역 마스크
    mask_region = (abs(SLM_single) > 1e-6);
    
    % ✅ 배경을 회색(128)으로 초기화!
    SLM_phase_single = uint8(128 * ones(Nx, Ny));
    
    % 마스크 영역만 위상 변환
    if any(mask_region(:))
        phase_values = angle(SLM_single(mask_region));
        SLM_phase_single(mask_region) = uint8(mod(round(256 * (phase_values + pi) / (2*pi)), 256));
    end
    
    % ===== 시각화 =====
    figure('Position', [100 + (planeIdx-1)*250, 100, 800, 700]);
    imagesc(SLM_phase_single.');
    axis equal tight;
    colormap(gray(256));
    caxis([0 255]);
    title(sprintf('🎯 Plane %d Only - %s Mode', planeIdx, patternName), ...
          'FontSize', 14, 'FontWeight', 'bold');
    colorbar('FontSize', 11);
    xlabel('X (pixels)', 'FontSize', 12);
    ylabel('Y (pixels)', 'FontSize', 12);
    set(gca, 'FontSize', 11);
    
    % ===== 이미지 저장 =====
    filename = sprintf('SLM_Plane%d_%s.png', planeIdx, patternName);
    imwrite(SLM_phase_single.', filename);
    fprintf('✅ 저장 완료: %s (중심: x=%d, y=%d)\n', filename, center_x, center_y);
    
end

fprintf('\n🎉 모든 개별 Plane 이미지 생성 완료!\n');

% ===== 위치 정보 출력 =====
fprintf('\n📍 Plane 위치 정보:\n');
fprintf('%-8s %-10s %-10s %-15s %-15s\n', 'Plane', 'Center X', 'Center Y', 'X Range', 'Y Range');
fprintf('%-8s %-10s %-10s %-15s %-15s\n', '-----', '--------', '--------', '-------', '-------');

for planeIdx = 1:planeCount
    dx = ((planeIdx - 0.5) - planeCount/2.0) * maskSpacing_pixels;
    center_x = round(Nx/2 + dx);
    center_y = round(Ny/2);
    half_size = round(beamDiameter_pixels/2);
    
    x_start = center_x - half_size + 1;
    x_end = center_x + half_size;
    y_start = center_y - half_size + 1;
    y_end = center_y + half_size;
    
    fprintf('%-8d %-10d %-10d %-15s %-15s\n', ...
            planeIdx, center_x, center_y, ...
            sprintf('%d~%d', x_start, x_end), ...
            sprintf('%d~%d', y_start, y_end));
end

%{
%% ========== 디버깅 코드 ==========

% SLM 복소수 필드 확인
fprintf('=== SLM 복소수 필드 ===\n');
fprintf('abs(SLM) 범위: %.2e ~ %.2f\n', min(abs(SLM(:))), max(abs(SLM(:))));
fprintf('배경 영역 abs 평균: %.2e\n', mean(abs(SLM(abs(SLM) < 0.1))));

% SLM_phase 확인
fprintf('\n=== SLM_phase (0-255) ===\n');
fprintf('전체 범위: %d ~ %d\n', min(SLM_phase(:)), max(SLM_phase(:)));
fprintf('배경 영역 평균: %.1f\n', mean(SLM_phase(abs(SLM) < 0.1)));
fprintf('패턴 영역 평균: %.1f\n', mean(SLM_phase(abs(SLM) > 0.5)));

% 히스토그램
figure;
histogram(SLM_phase(:), 50);
title('SLM Phase 분포');
xlabel('Phase (0-255)');
ylabel('픽셀 수');
%}
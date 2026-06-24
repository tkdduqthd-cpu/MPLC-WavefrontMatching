%{

figure(2);
% 그래프 그리기

% planeIdx, modeIdx 돌리면서 Total에 합치기
for planeIdx=1:planeCount
    % single은 최적화, 같은 0인데 64비트 -> 32비트로 만들기
    TOTAL = single(0);
    for modeIdx=1:modeCount
        % forward 빛을 planeIdx, modeIdx마다 64x64로 가져오기
        % Intensity 보기 위해서 필드 제곱하고 압축
        TOTAL = TOTAL+squeeze(abs(FIELDS(1,planeIdx,modeIdx,:,:)).^2);
    end
    
    TOTAL2 = single(0);
    for modeIdx=1:modeCount
        % backward 빛을 planeIdx, modeIdx마다 64x64로 가져오기
        % 빛의 세기, 전기장 제곱
        TOTAL2 = TOTAL2+squeeze(abs(FIELDS(2,planeIdx,modeIdx,:,:)).^2);
    end
    
    %Sum of all mode intensities in the forward direction
    % 첫번째 줄
    % 세로 칸 수 3, 가로 칸 수 planecount(7), 지금 그리는 그래프 planecount
    % image scale, 64x64 Total을 이미지로 바꿔주기, 색깔칠해서
    % axis equal 가로 세로 1대1 비율로
    % axis off x축 y축 지우기
    subplot(3,planeCount,planeIdx);
    imagesc(TOTAL);
    axis equal;
    axis off;
    
    %Sum of all mode intensities in the backward direction
    % 두번째 줄
    % backward도 똑같이 해주기
    subplot(3,planeCount,planeIdx+planeCount);
    imagesc(TOTAL2);
    axis equal;
    axis off;
    
    %Angle of the masks
    % 세번째 줄
    % 업데이트 된 마스크들의 위상지도 뽑아서 64x64 -pi ~ pi 그려주기
    % Color limit해서 -pi ~ pi까지로 색깔 고정해주기 
    % setting하기, get current axes의 color limit을 -pi~pi로
    subplot(3,planeCount,planeIdx+2.*planeCount);
    imagesc(squeeze(angle(MASKS(planeIdx,:,:))));
    axis equal;
    axis off;
    set(gca,'CLim',[-pi pi]);
end
%}


%{
figure(2);

plotCols = planeCount + 1;  % 기존 7칸 + 추가 1칸 = 8칸

for planeIdx = 1:planeCount
    TOTAL = single(0);
    for modeIdx = 1:modeCount
        TOTAL = TOTAL + squeeze(abs(FIELDS(1, planeIdx, modeIdx, :, :)).^2);
    end
    
    TOTAL2 = single(0);
    for modeIdx = 1:modeCount
        TOTAL2 = TOTAL2 + squeeze(abs(FIELDS(2, planeIdx, modeIdx, :, :)).^2);
    end
    
    % 첫번째 줄: Forward intensity
    subplot(3, plotCols, planeIdx);
    imagesc(TOTAL);
    axis equal; axis off;
    
    % 두번째 줄: Backward intensity
    subplot(3, plotCols, planeIdx + plotCols);
    imagesc(TOTAL2);
    axis equal; axis off;
    
    % 세번째 줄: Mask phase
    subplot(3, plotCols, planeIdx + 2 * plotCols);
    imagesc(squeeze(angle(MASKS(planeIdx, :, :))));
    axis equal; axis off;
    set(gca, 'CLim', [-pi pi]);
end

% === 추가 칸: Forward - 7번 마스크 곱하고 전파한 결과 ===
TOTAL_FWD_OUT = single(0);
MASK_last = exp(-1i .* angle(squeeze(MASKS(planeCount, :, :))));
for modeIdx = 1:modeCount
    field = squeeze(FIELDS(1, planeCount, modeIdx, :, :));  % 7번 plane의 field
    field = field .* MASK_last;                               % 7번 마스크 곱하기
    field = propagate(field, H);                              % 정방향 전파
    TOTAL_FWD_OUT = TOTAL_FWD_OUT + abs(field).^2;
end

subplot(3, plotCols, plotCols);
imagesc(TOTAL_FWD_OUT);
axis equal; axis off;
title('Fwd Out');

% === 추가 칸: Backward - 1번 마스크 곱하고 역전파한 결과 ===
TOTAL_BWD_OUT = single(0);
MASK_first = exp(1i .* angle(squeeze(MASKS(1, :, :))));
for modeIdx = 1:modeCount
    field = squeeze(FIELDS(2, 1, modeIdx, :, :));            % 1번 plane의 field
    field = field .* MASK_first;                               % 1번 마스크 곱하기
    field = propagate(field, conj(H));                         % 역방향 전파
    TOTAL_BWD_OUT = TOTAL_BWD_OUT + abs(field).^2;
end

subplot(3, plotCols, 2 * plotCols);
imagesc(TOTAL_BWD_OUT);
axis equal; axis off;
title('Bwd Out');

% 세번째 줄 마지막 칸은 마스크 없으니까 비워두기
subplot(3, plotCols, 3 * plotCols);
axis off;
%}




% ===== 맨 위에 파라미터 추가 =====
% 마지막 출력 후 추가 전파 거리 (조절 가능)
extraPropDistance_fwd = 200e-3;   % Forward 출력 후 추가 전파 거리 [m]
extraPropDistance_bwd = 200e-3;   % Backward 출력 후 추가 전파 거리 [m]

% ===== graphFields 코드 수정 =====
figure(2);

plotCols = planeCount + 1;

for planeIdx = 1:planeCount
    TOTAL = single(0);
    for modeIdx = 1:modeCount
        TOTAL = TOTAL + squeeze(abs(FIELDS(1, planeIdx, modeIdx, :, :)).^2);
    end
    
    TOTAL2 = single(0);
    for modeIdx = 1:modeCount
        TOTAL2 = TOTAL2 + squeeze(abs(FIELDS(2, planeIdx, modeIdx, :, :)).^2);
    end
    
    subplot(3, plotCols, planeIdx);
    imagesc(TOTAL);
    axis equal; axis off;
    
    subplot(3, plotCols, planeIdx + plotCols);
    imagesc(TOTAL2);
    axis equal; axis off;
    
    subplot(3, plotCols, planeIdx + 2 * plotCols);
    imagesc(squeeze(angle(MASKS(planeIdx, :, :))));
    axis equal; axis off;
    set(gca, 'CLim', [-pi pi]);
end

% === Forward Out: 추가 전파 거리 적용 ===
if extraPropDistance_fwd == 0
    H_extra_fwd = H;  % 기본 planeSpacing만큼 전파
else
    H_extra_fwd = transferFunctionOfFreeSpace(X, Y, extraPropDistance_fwd, lambda);
    H_extra_fwd = H_extra_fwd .* (R < (kSpaceFilter .* maxR));
end

TOTAL_FWD_OUT = single(0);
MASK_last = exp(-1i .* angle(squeeze(MASKS(planeCount, :, :))));
for modeIdx = 1:modeCount
    field = squeeze(FIELDS(1, planeCount, modeIdx, :, :));
    field = field .* MASK_last;
    field = propagate(field, H_extra_fwd);
    TOTAL_FWD_OUT = TOTAL_FWD_OUT + abs(field).^2;
end

subplot(3, plotCols, plotCols);
imagesc(TOTAL_FWD_OUT);
axis equal; axis off;
if extraPropDistance_fwd == 0
    title(sprintf('Fwd Out (d=%.1fmm)', planeSpacing*1e3));
else
    title(sprintf('Fwd Out (d=%.1fmm)', extraPropDistance_fwd*1e3));
end

% === Backward Out: 추가 전파 거리 적용 ===
if extraPropDistance_bwd == 0
    H_extra_bwd = conj(H);  % 기본 planeSpacing만큼 역전파
else
    H_extra_bwd = conj(transferFunctionOfFreeSpace(X, Y, extraPropDistance_bwd, lambda));
    H_extra_bwd = H_extra_bwd .* (R < (kSpaceFilter .* maxR));
end

TOTAL_BWD_OUT = single(0);
MASK_first = exp(1i .* angle(squeeze(MASKS(1, :, :))));
for modeIdx = 1:modeCount
    field = squeeze(FIELDS(2, 1, modeIdx, :, :));
    field = field .* MASK_first;
    field = propagate(field, H_extra_bwd);
    TOTAL_BWD_OUT = TOTAL_BWD_OUT + abs(field).^2;
end

subplot(3, plotCols, 2 * plotCols);
imagesc(TOTAL_BWD_OUT);
axis equal; axis off;
if extraPropDistance_bwd == 0
    title(sprintf('Bwd Out (d=%.1fmm)', planeSpacing*1e3));
else
    title(sprintf('Bwd Out (d=%.1fmm)', extraPropDistance_bwd*1e3));
end

% 세번째 줄 마지막 칸 비우기
subplot(3, plotCols, 3 * plotCols);
axis off;

%Done. Happy moding.
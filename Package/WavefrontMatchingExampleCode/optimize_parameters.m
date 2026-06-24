%% ========================================
%% 함수 없이 직접 최적화
%% ========================================

clear all;
close all;

% === 계산 영역 설정 ===
downsample = 2;
Nx = 1024 / downsample;
pixelSize = downsample * 8e-6;
area_width = Nx * pixelSize;

fprintf('╔════════════════════════════════════════╗\n');
fprintf('║   Parameter Optimization Started       ║\n');
fprintf('╚════════════════════════════════════════╝\n\n');

% === 물리적 초기값 ===
target_m = 3;
target_n = 3;
HG_order = sqrt(2 * (target_m + target_n));
MFDout_init = (0.5 * area_width) / HG_order;
MFDin_init = MFDout_init / 3.5;

fprintf('Initial values:\n');
fprintf('  MFDin:  %.0f um\n', MFDin_init * 1e6);
fprintf('  MFDout: %.0f um\n\n', MFDout_init * 1e6);

% === 탐색 범위 (간단 버전: 2×2×2 = 8번) ===
MFDin_range = MFDin_init * [0.8, 1.2];
MFDout_range = MFDout_init * [0.8, 1.2];
rayleigh_range = [0.25, 0.35];

% === 결과 저장 ===
results = [];
bestFidelity = 0;
bestParams = struct('MFDin', 0, 'MFDout', 0, 'rayleigh', 0);

iterCount = 0;
totalIter = length(MFDin_range) * length(MFDout_range) * length(rayleigh_range);

tic;

% === Grid Search ===
for i = 1:length(MFDin_range)
    for j = 1:length(MFDout_range)
        for k = 1:length(rayleigh_range)
            iterCount = iterCount + 1;
            
            MFDin = MFDin_range(i);
            MFDout = MFDout_range(j);
            rayleigh_factor = rayleigh_range(k);
            
            fprintf('[%d/%d] Testing: MFDin=%4.0fum, MFDout=%4.0fum, rayleigh=%.2f\n', ...
                    iterCount, totalIter, MFDin*1e6, MFDout*1e6, rayleigh_factor);
            
            % ========================================
            % WFM 시뮬레이션 (여기서 직접 실행)
            % ========================================
            
            lambda = 1030e-9;
            planeCount = 4;
            modeCount = 1;
            Ny = Nx;
            
            % 레일리 거리
            w0_out = MFDout / 2;
            z_R_out = pi * w0_out^2 / lambda;
            planeSpacing = rayleigh_factor * z_R_out;
            arrayDistToFirstPlane = 20e-3;
            
            % Iteration
            iterationCount = 50;
            kSpaceFilter = 1;
            maskOffset = sqrt(1e-3 / (Nx * Ny * modeCount));
            
            % 좌표계
            X = ((1:Nx) - (Nx/2 + 0.5)) * pixelSize;
            Y = ((1:Ny) - (Ny/2 + 0.5)) * pixelSize;
            [X, Y] = meshgrid(X, Y);
            [TH, R] = cart2pol(X, Y);
            [X0, Y0] = pol2cart(TH, R);
            
            % 출력 모드
            [HG] = HGmodeMFD(X0, Y0, MFDout, target_m, target_n);
            MODES = zeros(modeCount, Ny, Nx, 'single');
            MODES(1, :, :) = HG;
            
            % 입력 모드
            x = 0;
            y = 0;
            Z = ones(size(X)) * arrayDistToFirstPlane;
            [SPOTS, ~] = fibreArrayXYZ(x, y, Z, X, Y, MFDin, lambda);
            
            % 필드 초기화
            FIELDS = zeros(2, planeCount, modeCount, Ny, Nx, 'single');
            MASKS = ones(planeCount, Ny, Nx, 'single');
            FIELDS(1, 1, :, :, :) = SPOTS;
            FIELDS(2, planeCount, :, :, :) = MODES;
            
            % Transfer Function
            H0 = transferFunctionOfFreeSpace(X, Y, planeSpacing, lambda);
            maxR = max(max(R));
            H = H0 .* (R < (kSpaceFilter * maxR));
            
            % Forward 초기화
            h = H;
            for planeIdx = 1:(planeCount - 1)
                MASK = exp(-1i * angle(squeeze(MASKS(planeIdx, :, :))));
                for modeIdx = 1:modeCount
                    field = squeeze(FIELDS(1, planeIdx, modeIdx, :, :));
                    field = field .* MASK;
                    field = propagate(field, h);
                    FIELDS(1, planeIdx + 1, modeIdx, :, :) = field;
                end
            end
            
            % Backward 초기화
            h = conj(H);
            for planeIdx = planeCount:-1:2
                MASK = exp(1i * angle(squeeze(MASKS(planeIdx, :, :))));
                for modeIdx = 1:modeCount
                    field = squeeze(FIELDS(2, planeIdx, modeIdx, :, :));
                    field = field .* MASK;
                    field = propagate(field, h);
                    FIELDS(2, planeIdx - 1, modeIdx, :, :) = field;
                end
            end
            
            % WFM Iteration
            for iter = 1:iterationCount
                % Forward
                h = H;
                for planeIdx = 1:(planeCount - 1)
                    dMASK = zeros(Ny, Nx, 'single');
                    for modeIdx = 1:modeCount
                        fieldForward = squeeze(FIELDS(1, planeIdx, modeIdx, :, :));
                        fieldBackward = squeeze(FIELDS(2, planeIdx, modeIdx, :, :));
                        dMASK = dMASK + conj(fieldForward) .* fieldBackward;
                    end
                    dMASK = dMASK + maskOffset;
                    MASKS(planeIdx, :, :) = squeeze(MASKS(planeIdx, :, :)) - dMASK;
                    
                    MASK = exp(-1i * angle(squeeze(MASKS(planeIdx, :, :))));
                    for modeIdx = 1:modeCount
                        field = squeeze(FIELDS(1, planeIdx, modeIdx, :, :));
                        field = field .* MASK;
                        field = propagate(field, h);
                        FIELDS(1, planeIdx + 1, modeIdx, :, :) = field;
                    end
                end
                
                % Backward
                h = conj(H);
                for planeIdx = planeCount:-1:2
                    dMASK = zeros(Ny, Nx, 'single');
                    for modeIdx = 1:modeCount
                        fieldForward = squeeze(FIELDS(1, planeIdx, modeIdx, :, :));
                        fieldBackward = squeeze(FIELDS(2, planeIdx, modeIdx, :, :));
                        dMASK = dMASK + conj(fieldForward) .* fieldBackward;
                    end
                    dMASK = dMASK + maskOffset;
                    MASKS(planeIdx, :, :) = squeeze(MASKS(planeIdx, :, :)) - dMASK;
                    
                    MASK = exp(1i * angle(squeeze(MASKS(planeIdx, :, :))));
                    for modeIdx = 1:modeCount
                        field = squeeze(FIELDS(2, planeIdx, modeIdx, :, :));
                        field = field .* MASK;
                        field = propagate(field, h);
                        FIELDS(2, planeIdx - 1, modeIdx, :, :) = field;
                    end
                end
            end
            
            % Fidelity 계산
            inputField = squeeze(FIELDS(1, 1, 1, :, :));
            outputField = squeeze(FIELDS(2, 1, 1, :, :));
            overlap = sum(sum(conj(inputField) .* outputField));
            fidelity = abs(overlap)^2 / (sum(abs(inputField(:)).^2) * sum(abs(outputField(:)).^2));
            
            close all;
            
            % ========================================
            % 결과 저장
            % ========================================
            
            fprintf('  → Fidelity = %.2f%%', fidelity * 100);
            
            results = [results; MFDin*1e6, MFDout*1e6, rayleigh_factor, fidelity*100];
            
            if fidelity > bestFidelity
                bestFidelity = fidelity;
                bestParams.MFDin = MFDin;
                bestParams.MFDout = MFDout;
                bestParams.rayleigh = rayleigh_factor;
                fprintf('  ★ NEW BEST!');
            end
            
            fprintf('\n\n');
        end
    end
end

elapsedTime = toc;

% === 최종 결과 ===
fprintf('\n');
fprintf('╔════════════════════════════════════════╗\n');
fprintf('║   OPTIMIZATION RESULTS                 ║\n');
fprintf('╚════════════════════════════════════════╝\n\n');
fprintf('Best Fidelity: %.2f%%\n', bestFidelity * 100);
fprintf('Optimal Parameters:\n');
fprintf('  MFDin:           %4.0f um\n', bestParams.MFDin * 1e6);
fprintf('  MFDout:          %4.0f um\n', bestParams.MFDout * 1e6);
fprintf('  rayleigh_factor: %.2f\n', bestParams.rayleigh);
fprintf('\nTotal Time: %.1f minutes\n', elapsedTime / 60);
fprintf('\n════════════════════════════════════════\n\n');

% 결과 저장
save('optimization_results.mat', 'results', 'bestParams', 'bestFidelity');

fprintf('Results saved to optimization_results.mat\n');
%% Blazed Grating - 3단계 시각화
%  그냥 복붙해서 돌리면 됨
clear; clc; close all;

%% 파라미터
lam = 550e-9;        % 파장 (m)
d   = 10e-6;         % 격자 주기 (m)
a   = 5e-6;          % 슬릿 폭 (m)
N   = 8;             % 슬릿 개수
mb  = 1;             % 블레이즈 차수

%% 각도 배열
theta = linspace(-0.15, 0.15, 50000);   % radian

%% ── Step 1: 단일 슬릿 envelope (sinc^2) ──
% 직사각형 aperture
alpha = pi * a * sin(theta) / lam;
env = ones(size(alpha));
mask = abs(alpha) > 1e-12;
env(mask) = (sin(alpha(mask)) ./ alpha(mask)).^2;

%% ── Step 2: 다중 슬릿 간섭 ──
delta = pi * d * sin(theta) / lam;
multi = ones(size(delta));
mask2 = abs(sin(delta)) > 1e-12;
multi(mask2) = (sin(N*delta(mask2)) ./ (N*sin(delta(mask2)))).^2;

%% ── Step 3: 블레이즈드 그레이팅 ──
%  envelope 중심을 블레이즈 각도만큼 shift
theta_B = asin(mb * lam / d);
alpha_B = pi * a * (sin(theta) - sin(theta_B)) / lam;
env_B = ones(size(alpha_B));
mask3 = abs(alpha_B) > 1e-12;
env_B(mask3) = (sin(alpha_B(mask3)) ./ alpha_B(mask3)).^2;

blazed = env_B .* multi;    % 최종 결과

%% ── 차수 위치 (m*lam/d) ──
m_list = -5:5;
theta_m = asin(m_list * lam / d);
theta_m_deg = rad2deg(theta_m);
theta_deg = rad2deg(theta);

%% ============================================================
%  그래프
%  ============================================================
figure('Position', [100 50 1100 850], 'Color', 'w');

% ---- Step 1 ----
subplot(3,1,1); hold on; grid on;
area(theta_deg, env, 'FaceColor', [0.3 0.6 1], 'FaceAlpha', 0.3, 'EdgeColor', 'none');
plot(theta_deg, env, 'Color', [0.3 0.6 1], 'LineWidth', 2);
for k = 1:length(m_list)
    xline(theta_m_deg(k), '--', sprintf('m=%d', m_list(k)), ...
        'Color', [0.5 0.5 0.5], 'Alpha', 0.5, 'FontSize', 8, ...
        'LabelVerticalAlignment', 'top');
end
ylim([0 1.15]); xlim([-8 8]);
ylabel('Intensity');
title('Step 1:  Single Slit Envelope  (sinc^2)', 'FontSize', 14, 'Color', [0.2 0.5 1]);

% ---- Step 2 ----
subplot(3,1,2); hold on; grid on;
area(theta_deg, multi, 'FaceColor', [0.3 0.8 0.3], 'FaceAlpha', 0.2, 'EdgeColor', 'none');
plot(theta_deg, multi, 'Color', [0.2 0.7 0.2], 'LineWidth', 1);
for k = 1:length(m_list)
    xline(theta_m_deg(k), '--', sprintf('m=%d', m_list(k)), ...
        'Color', [0.5 0.5 0.5], 'Alpha', 0.5, 'FontSize', 8, ...
        'LabelVerticalAlignment', 'top');
end
ylim([0 1.15]); xlim([-8 8]);
ylabel('Intensity');
title(sprintf('Step 2:  Multi-Slit Interference  (N = %d)', N), ...
    'FontSize', 14, 'Color', [0.2 0.7 0.2]);

% ---- Step 3 ----
subplot(3,1,3); hold on; grid on;

% 일반 그레이팅 (비교용, 회색)
normal = env .* multi;
area(theta_deg, normal, 'FaceColor', [0.7 0.7 0.7], 'FaceAlpha', 0.2, 'EdgeColor', 'none');
plot(theta_deg, normal, 'Color', [0.6 0.6 0.6], 'LineWidth', 0.8);

% 블레이즈드 그레이팅
area(theta_deg, blazed, 'FaceColor', [1 0.3 0.2], 'FaceAlpha', 0.3, 'EdgeColor', 'none');
plot(theta_deg, blazed, 'Color', [1 0.2 0.1], 'LineWidth', 1.5);

% 블레이즈 envelope 점선
plot(theta_deg, env_B, '--', 'Color', [1 0.2 0.1], 'LineWidth', 2);

for k = 1:length(m_list)
    xline(theta_m_deg(k), '--', sprintf('m=%d', m_list(k)), ...
        'Color', [0.5 0.5 0.5], 'Alpha', 0.5, 'FontSize', 8, ...
        'LabelVerticalAlignment', 'top');
end

% 블레이즈 피크 표시
xline(theta_m_deg(m_list == mb), '-', sprintf('  BLAZE m=%d', mb), ...
    'Color', [1 0 0], 'LineWidth', 2, 'FontSize', 11, ...
    'LabelVerticalAlignment', 'middle', 'FontWeight', 'bold');

ylim([0 1.15]); xlim([-8 8]);
xlabel('Angle (degrees)', 'FontSize', 12);
ylabel('Intensity');
title(sprintf('Step 3:  Blazed Grating = Envelope x Interference  (blaze m=%d)', mb), ...
    'FontSize', 14, 'Color', [1 0.2 0.1]);
legend('Normal grating', '', 'Blazed grating', '', 'Blazed envelope', ...
    'Location', 'northeast');

%% 콘솔 출력
fprintf('\n  Blaze angle = %.2f deg\n', rad2deg(theta_B));
fprintf('  Blaze order = m = %d\n\n', mb);
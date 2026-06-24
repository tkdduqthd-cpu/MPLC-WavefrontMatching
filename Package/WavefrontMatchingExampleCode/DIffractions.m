%% ========================================================================
%  "최종 큰 그림" — 투과 함수의 FT가 모든 걸 결정한다
%  t(x) → FT → E(θ) → |E|² = I(θ)
%  5가지 케이스를 한 번에 비교
%  ★ sinc 직접 구현 — Toolbox 불필요!
%  ========================================================================
clear; close all; clc;

%% --- sinc 함수 직접 정의 (Toolbox 대체) ---
% MATLAB sinc(x) = sin(πx)/(πx), sinc(0)=1
my_sinc = @(x) sin(pi*x + eps) ./ (pi*x + eps);
% eps 추가로 x=0에서 NaN 방지 (오차 무시 가능)

%% --- 공통 파라미터 ---
lambda = 0.5e-6;        % 파장 500 nm
a      = 5e-6;          % 슬릿 폭 5 µm
d      = 20e-6;         % 슬릿 간격 20 µm
N      = 8;             % 슬릿 개수

% 실공간 좌표 (투과 함수용)
dx = 0.05e-6;                          % 샘플링 간격
x  = (-200e-6 : dx : 200e-6)';        % 실공간 범위

% 각도 좌표 (far-field)
theta_max = 8;                         % degrees
dtheta    = 0.001;
theta_deg = (-theta_max : dtheta : theta_max)';
theta_rad = deg2rad(theta_deg);

%% --- 색상 설정 ---
c_blue   = [0.2 0.4 0.9];
c_green  = [0.1 0.7 0.3];
c_red    = [0.9 0.2 0.2];
c_orange = [1.0 0.5 0.0];
c_purple = [0.6 0.2 0.8];

%% ========================================================================
%  CASE 1: rect → sinc² (단일 슬릿)
%  ========================================================================
t1 = double(abs(x) <= a/2);   % rect 함수

beta1 = pi * a * sin(theta_rad) / lambda;
% sinc(β/π) = sin(β)/β  →  직접 계산
E1 = sin(beta1 + eps) ./ (beta1 + eps);
I1 = abs(E1).^2;

%% ========================================================================
%  CASE 2: comb → 디리클레 커널² (다중 슬릿 간섭만, 점 슬릿)
%  ========================================================================
t2 = zeros(size(x));
for n = 0:N-1
    [~, idx] = min(abs(x - n*d + (N-1)*d/2));  % 중심 맞춤
    t2(idx) = 1;
end

delta2 = pi * d * sin(theta_rad) / lambda;

% 디리클레 커널: sin(Nδ) / (N sin(δ))
% 분모=0인 점 (주 극대) 처리
numer = sin(N * delta2);
denom = N * sin(delta2);

E2 = zeros(size(delta2));
singular = abs(denom) < 1e-12;
E2(~singular) = numer(~singular) ./ denom(~singular);

% 주 극대에서의 값: limit = ±1
for k = -20:20
    mask = abs(delta2 - k*pi) < 1e-8;
    if any(mask)
        E2(mask) = cos(k*(N-1)*pi);  % = (-1)^(k*(N-1))
    end
end
I2 = abs(E2).^2;

%% ========================================================================
%  CASE 3: rect * comb → sinc² × 디리클레² (실제 다중 슬릿)
%  ========================================================================
t3 = zeros(size(x));
for n = 0:N-1
    center = n*d - (N-1)*d/2;
    t3 = t3 + double(abs(x - center) <= a/2);
end

I3 = I1 .* I2;   % sinc² × 디리클레²

%% ========================================================================
%  CASE 4: blazed rect → shifted sinc² (Blazed Grating)
%  ========================================================================
m_blaze    = 1;                                    % blaze를 m=1에 맞춤
theta_b    = asin(m_blaze * lambda / d);           % blaze 각도
blaze_freq = sin(theta_b) / lambda;                % 공간주파수

% 투과 함수: rect × linear phase
t4 = zeros(size(x));
for n = 0:N-1
    center = n*d - (N-1)*d/2;
    rect_n = double(abs(x - center) <= a/2);
    t4 = t4 + rect_n .* exp(1i * 2*pi * blaze_freq * (x - center));
end

% shifted sinc envelope: sin(β')/β' where β' uses (sinθ - sinθ_b)
beta4_shifted = pi * a * (sin(theta_rad) - sin(theta_b)) / lambda;
E4_env = sin(beta4_shifted + eps) ./ (beta4_shifted + eps);
I4_env = abs(E4_env).^2;

I4 = I4_env .* I2;   % shifted sinc² × 디리클레²

%% ========================================================================
%  CASE 5: exp(iαx³) → Airy function (Cubic Phase)
%  ★ FFT 기반으로 빠르게 계산!
%  ========================================================================
alpha_cubic = 80e15;   % cubic phase 강도 (m^-3)
t5 = exp(1i * alpha_cubic * x.^3);

% FFT 기반 far-field 계산
Nfft = 2^18;  % zero-padding으로 해상도 확보
T5 = fftshift(fft(t5, Nfft)) * dx;
f_axis = (-Nfft/2 : Nfft/2-1) / (Nfft * dx);   % spatial frequency axis
theta5_rad = asin(max(min(f_axis * lambda, 1), -1));  % freq → angle
theta5_deg = rad2deg(theta5_rad);

I5_raw = abs(T5).^2;
I5_raw = I5_raw / max(I5_raw);   % 정규화

% theta 범위 제한
valid5 = abs(theta5_deg) <= theta_max;

%% ========================================================================
%  FIGURE 1: 투과 함수 (왼쪽) & Far-field 패턴 (오른쪽)
%  ========================================================================
figure('Position', [50 50 1600 950], 'Color', 'w');

% ---- Case 1 ----
subplot(5,2,1);
plot(x*1e6, real(t1), 'Color', c_blue, 'LineWidth', 2);
xlim([-80 80]); ylim([-0.2 1.3]);
title('\bf① t(x) = rect(x/a)', 'FontSize', 12, 'Color', c_blue, 'Interpreter', 'tex');
ylabel('Amplitude'); xlabel('x (\mum)');
grid on; set(gca, 'FontSize', 10);

subplot(5,2,2);
area(theta_deg, I1, 'FaceColor', c_blue, 'FaceAlpha', 0.3, 'EdgeColor', c_blue, 'LineWidth', 2);
xlim([-theta_max theta_max]); ylim([0 1.1]);
title('\bfFT \rightarrow sinc^2(\theta)', 'FontSize', 12, 'Color', c_blue, 'Interpreter', 'tex');
ylabel('Intensity'); xlabel('\theta (degrees)');
grid on; set(gca, 'FontSize', 10);

% ---- Case 2 ----
subplot(5,2,3);
stem(x*1e6, t2, 'Color', c_green, 'LineWidth', 2, 'MarkerSize', 6, ...
     'MarkerFaceColor', c_green);
xlim([-80 80]); ylim([-0.2 1.3]);
title('\bf② t(x) = comb (N=8 point slits)', 'FontSize', 12, 'Color', c_green, 'Interpreter', 'tex');
ylabel('Amplitude'); xlabel('x (\mum)');
grid on; set(gca, 'FontSize', 10);

subplot(5,2,4);
area(theta_deg, I2, 'FaceColor', c_green, 'FaceAlpha', 0.3, 'EdgeColor', c_green, 'LineWidth', 2);
xlim([-theta_max theta_max]); ylim([0 1.1]);
title('\bfFT \rightarrow Dirichlet Kernel^2', 'FontSize', 12, 'Color', c_green, 'Interpreter', 'tex');
ylabel('Intensity'); xlabel('\theta (degrees)');
grid on; set(gca, 'FontSize', 10);

% ---- Case 3 ----
subplot(5,2,5);
plot(x*1e6, real(t3), 'Color', c_red, 'LineWidth', 2);
xlim([-80 80]); ylim([-0.2 1.3]);
title('\bf③ t(x) = rect \ast comb (real multi-slit)', 'FontSize', 12, 'Color', c_red, 'Interpreter', 'tex');
ylabel('Amplitude'); xlabel('x (\mum)');
grid on; set(gca, 'FontSize', 10);

subplot(5,2,6);
area(theta_deg, I3, 'FaceColor', c_red, 'FaceAlpha', 0.3, 'EdgeColor', c_red, 'LineWidth', 2); hold on;
plot(theta_deg, I1, '--', 'Color', c_blue, 'LineWidth', 1.5);
xlim([-theta_max theta_max]); ylim([0 1.1]);
title('\bfFT \rightarrow sinc^2 \times Dirichlet^2', 'FontSize', 12, 'Color', c_red, 'Interpreter', 'tex');
ylabel('Intensity'); xlabel('\theta (degrees)');
legend('sinc^2 \times Dir^2', 'sinc^2 envelope', 'Location', 'northeast', 'FontSize', 8);
grid on; set(gca, 'FontSize', 10);

% ---- Case 4 ----
subplot(5,2,7);
plot(x*1e6, real(t4), 'Color', c_orange, 'LineWidth', 1.5); hold on;
plot(x*1e6, imag(t4), '--', 'Color', c_orange*0.7, 'LineWidth', 1);
xlim([-80 80]); ylim([-1.3 1.3]);
title('\bf④ t(x) = rect \cdot e^{i2\pi f_b x} \ast comb (Blazed)', 'FontSize', 12, 'Color', c_orange, 'Interpreter', 'tex');
ylabel('Amplitude'); xlabel('x (\mum)');
legend('Real', 'Imag', 'Location', 'northeast', 'FontSize', 8);
grid on; set(gca, 'FontSize', 10);

subplot(5,2,8);
area(theta_deg, I4, 'FaceColor', c_orange, 'FaceAlpha', 0.3, 'EdgeColor', c_orange, 'LineWidth', 2); hold on;
plot(theta_deg, I4_env, '--', 'Color', [0.8 0.3 0], 'LineWidth', 1.5);
plot(theta_deg, I1, ':', 'Color', c_blue, 'LineWidth', 1);
xlim([-theta_max theta_max]); ylim([0 1.1]);
title('\bfFT \rightarrow shifted sinc^2 \times Dirichlet^2 (Blazed)', 'FontSize', 12, 'Color', c_orange, 'Interpreter', 'tex');
ylabel('Intensity'); xlabel('\theta (degrees)');
legend('Blazed', 'Shifted env', 'Original env', 'Location', 'northeast', 'FontSize', 8);
grid on; set(gca, 'FontSize', 10);

% ---- Case 5 ----
subplot(5,2,9);
x_plot = x(abs(x) < 50e-6);
t5_plot = exp(1i * alpha_cubic * x_plot.^3);
plot(x_plot*1e6, real(t5_plot), 'Color', c_purple, 'LineWidth', 1); hold on;
plot(x_plot*1e6, imag(t5_plot), '--', 'Color', c_purple*0.7, 'LineWidth', 0.8);
xlim([-50 50]); ylim([-1.5 1.5]);
title('\bf⑤ t(x) = exp(i\alpha x^3) (Cubic Phase)', 'FontSize', 12, 'Color', c_purple, 'Interpreter', 'tex');
ylabel('Amplitude'); xlabel('x (\mum)');
legend('Real', 'Imag', 'Location', 'northeast', 'FontSize', 8);
grid on; set(gca, 'FontSize', 10);

subplot(5,2,10);
area(theta5_deg(valid5), I5_raw(valid5), 'FaceColor', c_purple, 'FaceAlpha', 0.3, ...
     'EdgeColor', c_purple, 'LineWidth', 2);
xlim([-theta_max theta_max]); ylim([0 1.1]);
title('\bfFT \rightarrow Airy Function', 'FontSize', 12, 'Color', c_purple, 'Interpreter', 'tex');
ylabel('Intensity'); xlabel('\theta (degrees)');
grid on; set(gca, 'FontSize', 10);

% --- 전체 제목 ---
sgtitle({'\bf\fontsize{16}Scalar Diffraction: t(x) \rightarrow FT \rightarrow I(\theta) = |FT\{t(x)\}|^2', ...
         '\fontsize{11}Left: Transmittance t(x)  |  Right: Far-field Pattern I(\theta)'}, ...
         'Interpreter', 'tex', 'Color', [0.2 0.2 0.2]);

%% ========================================================================
%  FIGURE 2: 요약 다이어그램 (화살표 + 수식)
%  ========================================================================
figure('Position', [100 100 1200 700], 'Color', 'w');
ax2 = axes('Position', [0 0 1 1], 'Visible', 'off'); hold on;

% 각 케이스 정보
labels_L = {
    't(x) = rect(x/a)'
    't(x) = comb  (\Sigma\delta)'
    't(x) = rect * comb'
    't(x) = rect \cdot e^{i2\pi f_b x} * comb'
    't(x) = exp(i\alpha x^3)'
};
labels_R = {
    'I(\theta) = sinc^2'
    'I(\theta) = Dirichlet^2'
    'I(\theta) = sinc^2 \times Dirichlet^2'
    'I(\theta) = shifted sinc^2 \times Dir^2'
    'I(\theta) = Airy function'
};
meanings = {
    'Single Slit Diffraction'
    'Multi-Slit Interference (point)'
    'Real Multi-Slit (diffraction + interference)'
    'Blazed Grating (energy steering)'
    'Cubic Phase \rightarrow Airy Beam'
};
nums = {'\bf1', '\bf2', '\bf3', '\bf4', '\bf5'};
clrs = {c_blue; c_green; c_red; c_orange; c_purple};

for k = 1:5
    y = 0.88 - (k-1)*0.155;
    
    % 번호 원
    rectangle('Position', [0.02, y-0.03, 0.04, 0.06], 'Curvature', [1 1], ...
              'FaceColor', clrs{k}, 'EdgeColor', 'none');
    text(0.04, y, nums{k}, 'FontSize', 14, 'Color', 'w', ...
         'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle');
    
    % 왼쪽: 투과 함수
    rectangle('Position', [0.08, y-0.04, 0.25, 0.08], 'Curvature', [0.1 0.3], ...
              'FaceColor', [clrs{k} 0.12], 'EdgeColor', clrs{k}, 'LineWidth', 2);
    text(0.205, y, labels_L{k}, 'FontSize', 13, 'FontWeight', 'bold', ...
         'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
         'Interpreter', 'tex');
    
    % 화살표
    annotation('textarrow', [0.37 0.44], [y y], ...
        'String', '  FT \rightarrow |  |^2  ', ...
        'FontSize', 11, 'FontWeight', 'bold', ...
        'Color', [0.4 0.4 0.4], 'HeadStyle', 'vback2', ...
        'Interpreter', 'tex');
    
    % 오른쪽: 결과
    rectangle('Position', [0.47, y-0.04, 0.30, 0.08], 'Curvature', [0.1 0.3], ...
              'FaceColor', [clrs{k} 0.08], 'EdgeColor', clrs{k}, 'LineWidth', 2);
    text(0.62, y, labels_R{k}, 'FontSize', 13, 'FontWeight', 'bold', ...
         'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
         'Interpreter', 'tex');
    
    % 물리적 의미
    text(0.88, y, meanings{k}, 'FontSize', 10, 'FontAngle', 'italic', ...
         'HorizontalAlignment', 'center', 'VerticalAlignment', 'middle', ...
         'Color', clrs{k}*0.7, 'Interpreter', 'tex');
end

% 제목
text(0.5, 0.97, '\bf\fontsize{18}Scalar Diffraction: Transmittance \rightarrow FT \rightarrow Far-field', ...
     'HorizontalAlignment', 'center', 'Interpreter', 'tex', 'Color', [0.15 0.15 0.15]);
text(0.5, 0.93, 'E_{far}(\theta) = FT\{ t(x) \}    \rightarrow    I(\theta) = |E_{far}|^2', ...
     'FontSize', 13, 'HorizontalAlignment', 'center', ...
     'Color', [0.3 0.3 0.3], 'Interpreter', 'tex');

xlim([0 1]); ylim([0 1]);

%% ========================================================================
%  FIGURE 3: Cubic Phase 2D 시각화
%  ========================================================================
figure('Position', [150 150 600 500], 'Color', 'w');

Npts = 500;
xy = linspace(-1, 1, Npts);
[X, Y] = meshgrid(xy, xy);

alpha_2d = 15;   % 시각화용 스케일
phase_cubic = alpha_2d * (X.^3 + Y.^3);
phase_wrapped = mod(phase_cubic + pi, 2*pi) - pi;   % -π ~ π wrap

imagesc(xy, xy, phase_wrapped);
axis xy equal tight;
colormap(hsv(256));
cb = colorbar;
cb.Ticks = [-pi, -pi/2, 0, pi/2, pi];
cb.TickLabels = {'-\pi', '-\pi/2', '0', '\pi/2', '+\pi'};
caxis([-pi pi]);
xlabel('x', 'FontSize', 13);
ylabel('y', 'FontSize', 13);
title('\bf(c) Cubic Phase: \phi(x,y) = \alpha(x^3 + y^3)', ...
      'FontSize', 14, 'Interpreter', 'tex');
set(gca, 'FontSize', 11);

% y=0 점선
hold on;
plot([-1 1], [0 0], 'w--', 'LineWidth', 1.5);
text(0.5, 0.08, 'y = 0', 'Color', 'w', 'FontSize', 10);

fprintf('\n=== 완료! (Toolbox 불필요) ===\n');
fprintf('Figure 1: 5가지 투과 함수 & Far-field 패턴 비교\n');
fprintf('Figure 2: 요약 다이어그램 (t(x) → FT → I(θ))\n');
fprintf('Figure 3: Cubic Phase 2D 시각화\n');
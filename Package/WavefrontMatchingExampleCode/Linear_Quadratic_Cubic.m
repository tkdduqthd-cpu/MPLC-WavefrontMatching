
clear; close all; clc;

%% Grid
N = 800;              % number of pixels
L = 8e-3;             % physical size [m]
x = linspace(-L/2, L/2, N);
y = linspace(-L/2, L/2, N);
[X,Y] = meshgrid(x,y);

%% Coordinate scaling for convenience
% normalize coordinates to roughly [-1,1]
xn = X / max(abs(x));
yn = Y / max(abs(y));

%% Define phase terms
% 1) Linear phase
ax = 20*pi;     % tilt in x
ay = 10*pi;     % tilt in y
phi_linear = ax*xn + ay*yn;

% 2) Quadratic phase
% isotropic lens-like phase
b = 18*pi;
phi_quad = b*(xn.^2 + yn.^2);

% 3) Cubic phase
% Airy-like, asymmetry mainly in x
c = 30*pi;
phi_cubic = c*(xn.^3);

% optional 2D cubic:
% phi_cubic = c*(xn.^3 + yn.^3);

% 4) Mixed phase
phi_mixed = phi_linear + 0.8*phi_quad + 0.6*phi_cubic;

%% Wrap phases to [-pi, pi]
wrap = @(phi) angle(exp(1i*phi));

phiL_w = wrap(phi_linear);
phiQ_w = wrap(phi_quad);
phiC_w = wrap(phi_cubic);
phiM_w = wrap(phi_mixed);

%% Plot
figure('Color','w','Position',[100 100 1200 900]);

subplot(2,2,1);
imagesc(xn(1,:), yn(:,1), phiL_w);
axis image; set(gca,'YDir','normal');
title('Linear phase');
colormap(gca, hsv);
colorbar;
caxis([-pi pi]);

subplot(2,2,2);
imagesc(xn(1,:), yn(:,1), phiQ_w);
axis image; set(gca,'YDir','normal');
title('Quadratic phase');
colormap(gca, hsv);
colorbar;
caxis([-pi pi]);

subplot(2,2,3);
imagesc(xn(1,:), yn(:,1), phiC_w);
axis image; set(gca,'YDir','normal');
title('Cubic phase');
colormap(gca, hsv);
colorbar;
caxis([-pi pi]);

subplot(2,2,4);
imagesc(xn(1,:), yn(:,1), phiM_w);
axis image; set(gca,'YDir','normal');
title('Mixed: linear + quadratic + cubic');
colormap(gca, hsv);
colorbar;
caxis([-pi pi]);


%------------------------------------------------------------------------%

%{
clear; close all; clc;

%% 1D coordinate
N = 2000;
x = linspace(-1,1,N);

%% Phase definitions
phi_lin  = 8*pi*x;
phi_quad = 10*pi*x.^2;
phi_cub  = 14*pi*x.^3;

wrap = @(phi) angle(exp(1i*phi));

%% Plot unwrapped and wrapped
figure('Color','w','Position',[100 100 1200 700]);

subplot(2,3,1);
plot(x, phi_lin, 'LineWidth',1.5); grid on;
title('Linear unwrapped'); xlabel('x'); ylabel('\phi(x)');

subplot(2,3,2);
plot(x, phi_quad, 'LineWidth',1.5); grid on;
title('Quadratic unwrapped'); xlabel('x'); ylabel('\phi(x)');

subplot(2,3,3);
plot(x, phi_cub, 'LineWidth',1.5); grid on;
title('Cubic unwrapped'); xlabel('x'); ylabel('\phi(x)');

subplot(2,3,4);
plot(x, wrap(phi_lin), 'LineWidth',1.5); grid on;
title('Linear wrapped'); xlabel('x'); ylabel('wrapped phase');

subplot(2,3,5);
plot(x, wrap(phi_quad), 'LineWidth',1.5); grid on;
title('Quadratic wrapped'); xlabel('x'); ylabel('wrapped phase');

subplot(2,3,6);
plot(x, wrap(phi_cub), 'LineWidth',1.5); grid on;
title('Cubic wrapped'); xlabel('x'); ylabel('wrapped phase');
%}

%{
clear; close all; clc;

%% 1D coordinate
N = 2000;
x = linspace(-1,1,N);

%% Phase definitions
phi_lin  = 8*pi*x;
phi_quad = 10*pi*x.^2;
phi_cub  = 14*pi*x.^3;

wrap = @(phi) angle(exp(1i*phi));

%% Plot unwrapped and wrapped
figure('Color','w','Position',[100 100 1200 700]);

subplot(2,3,1);
plot(x, phi_lin, 'LineWidth',1.5); grid on;
title('Linear unwrapped'); xlabel('x'); ylabel('\phi(x)');

subplot(2,3,2);
plot(x, phi_quad, 'LineWidth',1.5); grid on;
title('Quadratic unwrapped'); xlabel('x'); ylabel('\phi(x)');

subplot(2,3,3);
plot(x, phi_cub, 'LineWidth',1.5); grid on;
title('Cubic unwrapped'); xlabel('x'); ylabel('\phi(x)');

subplot(2,3,4);
plot(x, wrap(phi_lin), 'LineWidth',1.5); grid on;
title('Linear wrapped'); xlabel('x'); ylabel('wrapped phase');

subplot(2,3,5);
plot(x, wrap(phi_quad), 'LineWidth',1.5); grid on;
title('Quadratic wrapped'); xlabel('x'); ylabel('wrapped phase');

subplot(2,3,6);
plot(x, wrap(phi_cub), 'LineWidth',1.5); grid on;
title('Cubic wrapped'); xlabel('x'); ylabel('wrapped phase');
%}

%% ===== 2D Phase Masks (Figure 2) =====

N = 512;
v = linspace(-1, 1, N);
[X, Y] = meshgrid(v, v);

wrap = @(phi) angle(exp(1i*phi));

%% Phase 정의 (2D)
phi_lin  = 8*pi*X;                       % linear tilt (x 방향)
phi_quad = 10*pi*(X.^2 + Y.^2);         % quadratic (렌즈)
phi_cub  = 14*pi*(X.^3 + Y.^3);         % cubic (Airy)

%% Wrapping
phi_lin_w  = wrap(phi_lin);
phi_quad_w = wrap(phi_quad);
phi_cub_w  = wrap(phi_cub);

%% 1D 단면 (center row)
mid = round(N/2);
prof_lin  = phi_lin_w(mid, :);
prof_quad = phi_quad_w(mid, :);
prof_cub  = phi_cub_w(mid, :);

%% ===== Figure 2: 2D mask (위) + 1D center-row profile (아래) =====
figure('Name','Fig2: 2D Phase Masks + 1D Profile', ...
       'Color','w','Position',[80 80 1400 800]);

titles_2d = {'(a) Linear Phase', '(b) Quadratic Phase', '(c) Cubic Phase'};
masks     = {phi_lin_w, phi_quad_w, phi_cub_w};
profs     = {prof_lin,  prof_quad,  prof_cub};
colors    = {'b','r','m'};

% --- 윗줄: 2D wrapped phase mask ---
for k = 1:3
    subplot(2, 3, k);
    imagesc(v, v, masks{k});
    axis image; axis xy;
    colormap(hsv);
    caxis([-pi pi]);
    xlabel('x'); ylabel('y');
    title(titles_2d{k}, 'FontSize', 13, 'FontWeight', 'bold');
    
    % 중심 row 위치 표시 (빨간 점선)
    hold on;
    yline(0, 'w--', 'LineWidth', 1.2);
    hold off;
    
    if k == 3
        cb = colorbar;
        cb.Ticks = [-pi, 0, pi];
        cb.TickLabels = {'-\pi','0','+\pi'};
        cb.Label.String = 'Phase [rad]';
    end
end

% --- 아랫줄: 1D center-row wrapped profile ---
titles_1d = {'Linear — center row', ...
             'Quadratic — center row', ...
             'Cubic — center row'};

for k = 1:3
    subplot(2, 3, 3+k);
    plot(v, profs{k}, colors{k}, 'LineWidth', 0.8);
    grid on;
    xlabel('x (pixel position)');
    ylabel('Wrapped phase [rad]');
    title(titles_1d{k}, 'FontSize', 12);
    ylim([-pi pi]*1.15);
    yticks([-pi, 0, pi]);
    yticklabels({'-\pi','0','+\pi'});
end

sgtitle('Figure 2: 2D Phase Masks + 1D Cross-section (center row)', ...
        'FontSize', 15, 'FontWeight', 'bold');

disp('=== Figure 2 생성 완료 ===');

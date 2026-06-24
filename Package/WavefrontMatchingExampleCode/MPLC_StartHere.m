%{
clear all;
% close all;
% 코딩 다 지우고 새로 시작하기

% Settings this flag will view the 210 mode mask from the paper. No mask
% updating. Setting this flag to zero will start calculating a new mask.
% 마스크 직접 만들기(0은 새로 만드는거, 1은 논문에서 만들어 놓은거)
% 마스크는 씌우게 되는 위상, 만들어서 씌우는 것
viewMaskFromPaper = 0;

% total mode groups
% 모드 그룹의 개수, 1+2+...20 = 210를 모드카운트에 넣기
maxMG = 20;
% modeCount = sum(1:maxMG);
modeCount = 1

% Centre Wavelength
% 소스로 사용하는 레이저 파장대
lambda = 1565e-9;

% Downsample the simulations N times from full-res
% 해상도 낮춰서 빠르게 계산하기, 4배 blurring
downsample = 2;

% Phase mask pixel pitch
% downsample이랑 SLM의 픽셀 크기 8um 곱해서 픽셀크기 정해주기
% blurring한 만큼 pixel 키워줘서 전체 면적 유지하기
pixelSize = downsample.*8e-6;

% Total number of planes
% SLM 평면 개수
planeCount = 4;

% Plane spacing
% SLM-거울-SLM까지 걸리는 거리, 플레인과 플레인의 거리
% 플레인은 진짜 물리적인 평면 생각하면 됨
% 거울은 Flat mirror 사용했다는 가정, phase 변화 X

% === 기준점: planeCount=4, downsample=4에서 잘 됐던 설정 ===
% 원래 값은 25.1mm*6=170.6mm
ref_planeCount = 4;
ref_downsample = 4;
ref_planeSpacing = 25.14e-3;
ref_totalLength = (ref_planeCount - 1) * ref_planeSpacing;  % 75.42mm

% === Rayleigh 스케일링 (수정!) ===
% downsample 커지면 → 영역 작아짐 → 전파거리 짧아져야 함
% downsample 작아지면 → 영역 커짐 → 전파거리 길어도 됨
%
% 영역 비율: ref_downsample / downsample
%   ds=4→2: 영역 2배
%   ds=4→1: 영역 4배
%   ds=4→8: 영역 0.5배
%
% 전파거리 ∝ 영역^2 (레일리 길이 스케일링)
% rayleighRatio = (ref_downsample / downsample)^2

rayleighRatio = (ref_downsample / downsample)^2;

% 총 시스템 길이 = 기준 길이 × rayleigh 비율
totalSystemLength = ref_totalLength / rayleighRatio;
%totalSystemLength = 3 * 25.14e-3;

planeSpacing = totalSystemLength / (planeCount - 1);
% planeSpacing = 25.14e-3;
%planeSpacing = 44e-3;

% How far is the input SMF array from the first plane?
% Gaussian array과 SLM까지의 거리
%arrayDistToFirstPlane = 20e-3;
arrayDistToFirstPlane = 20e-3;

% Pixel counts of the masks and simulation in x and y dimensions
% 1이면 위에거, 0이면 밑에거. 256x256을 downsample(4배)만큼 줄이기
if (viewMaskFromPaper)
    Nx = 512./downsample;
    Ny = 384./downsample;
else
    Nx = 1024./downsample;
    Ny = 1024./downsample;
end

% number of total passes to run for
% 1이면 위에거, 0이면 밑에거(앞 뒤로 왔다갔다 하는 과정 100번 하기)
if (viewMaskFromPaper)
    iterationCount = 1;
else
    iterationCount = 100;
end

% Display graphs of fields/masks every N passes
% 10번 반복할때마다 그래프로 띄워주기
graphIterations = 10;

% Mode-field diameter (MFD) of input Gaussian beams
% 입력하는 MFD, Gaussian
% MFD 값 어떻게 측정..? 나중에..
%MFDin = 60e-6;
MFDin = 60e-6;

%Mode-field diameter (MFD) of the output Hermite-Gaussian beams
% 나오는 MFD, Hermite Gaussian
%MFDout = 400e-6;
MFDout = 800e-6;
%}

clear all;
% close all;

% number of total passes to run for
% 1이면 위에거, 0이면 밑에거(앞 뒤로 왔다갔다 하는 과정 100번 하기)
downsample = 2;

viewMaskFromPaper = 0;
if (viewMaskFromPaper)
    iterationCount = 1;
else
    iterationCount = 100;
end

% Pixel counts of the masks and simulation in x and y dimensions
% 1이면 위에거, 0이면 밑에거. 256x256을 downsample(4배)만큼 줄이기
if (viewMaskFromPaper)
    Nx = 512./downsample;
    Ny = 384./downsample;
else
    Nx = 1024./downsample;
    Ny = 1024./downsample;
end

% number of total passes to run for
% 1이면 위에거, 0이면 밑에거(앞 뒤로 왔다갔다 하는 과정 100번 하기)
if (viewMaskFromPaper)
    iterationCount = 1;
else
    iterationCount = 100;
end

% Display graphs of fields/masks every N passes
% 10번 반복할때마다 그래프로 띄워주기
graphIterations = 10;

maxMG = 20;
modeCount = 1;

% === 파장 설정 ===
lambda = 1030e-9;  % 중심 파장 (nm 단위로 바꾸려면 1565e-9)

% === 해상도 설정 ===
pixelSize = downsample * 8e-6;

% === 평면 개수 ===
planeCount = 4;

% === 빔 크기 설정 (먼저 정의 필요!) ===
MFDin = 350e-6;    % 입력 MFD 350
MFDout = 500e-6;   % 출력 MFD 500

% === 레일리 거리 계산 ===
w0_in = MFDin / 2;
w0_out = MFDout / 2;
z_R_in = pi * w0_in^2 / lambda;
z_R_out = pi * w0_out^2 / lambda;

% === 기준 설정 ===
ref_planeCount = 4;
ref_downsample = 4;
ref_planeSpacing = 25.14e-3;
ref_totalLength = (ref_planeCount - 1) * ref_planeSpacing;  % 75.42mm

% === Rayleigh 스케일링 ===
% 영역 비율에 따른 스케일링
rayleighRatio = (ref_downsample / downsample)^2;

% === 레일리 거리 기반 조정 ===
% planeSpacing이 출력 레일리 거리의 일정 비율이 되도록 설정
% 예: planeSpacing = 0.2 * z_R_in (입력 빔의 레일리 거리 중 20%)
rayleigh_factor = 0.25;  % 조절 가능한 파라미터 (0.2~0.5 추천)

% 방법 1: 레일리 거리 기반 (추천!)
planeSpacing = rayleigh_factor * z_R_in;
totalSystemLength = (planeCount - 1) * planeSpacing;

% 방법 2: 기존 스케일링 방식 (주석 처리)
% totalSystemLength = ref_totalLength / rayleighRatio;
% planeSpacing = totalSystemLength / (planeCount - 1);

% === 입력 거리 ===
arrayDistToFirstPlane = 20e-3;

% === 계산 영역 크기 ===
Nx = 512 / downsample;
Ny = 512 / downsample;
area_width = Nx * pixelSize;
area_height = Ny * pixelSize;

% ========================================
% === 명령창 출력 ===
% ========================================
fprintf('\n');
fprintf('========================================\n');
fprintf('=== Wavefront Matching 시뮬레이션 설정 ===\n');
fprintf('========================================\n\n');

fprintf('--- 파장 정보 ---\n');
fprintf('중심 파장 (lambda): %4.0f nm\n', lambda * 1e9);
fprintf('\n');

fprintf('--- 빔 크기 ---\n');
fprintf('입력 MFD: %3.0f um\n', MFDin * 1e6);
fprintf('출력 MFD: %3.0f um\n', MFDout * 1e6);
fprintf('\n');

fprintf('--- 레일리 거리 ---\n');
fprintf('입력 레일리 거리 (z_R_in):  %6.2f mm\n', z_R_in * 1000);
fprintf('출력 레일리 거리 (z_R_out): %6.2f mm\n', z_R_out * 1000);
fprintf('\n');

fprintf('--- 계산 영역 ---\n');
fprintf('해상도: %d × %d 픽셀\n', Nx, Ny);
fprintf('픽셀 크기: %2.0f um\n', pixelSize * 1e6);
fprintf('계산 영역 크기: %4.2f mm × %4.2f mm\n', area_width * 1000, area_height * 1000);
fprintf('\n');

fprintf('--- 전파 거리 ---\n');
fprintf('평면 개수 (planeCount): %d\n', planeCount);
fprintf('평면 간격 (planeSpacing): %5.2f mm\n', planeSpacing * 1000);
fprintf('총 시스템 길이: %5.2f mm\n', totalSystemLength * 1000);
fprintf('입력-첫 평면 거리: %5.2f mm\n', arrayDistToFirstPlane * 1000);
fprintf('\n');

fprintf('--- 레일리 비율 확인 ---\n');
fprintf('planeSpacing / z_R_out = %4.2f\n', planeSpacing / z_R_out);
if planeSpacing < z_R_out
    fprintf('✓ planeSpacing < z_R_out (적절!)\n');
else
    fprintf('✗ 경고: planeSpacing > z_R_out (거리가 너무 김)\n');
end
fprintf('\n');

fprintf('--- 빔 크기 비율 ---\n');
HG_m = 3;  % 나중에 설정할 값
HG_n = 3;
HG_effective_size = sqrt(2 * (HG_m + HG_n)) * w0_out;
beam_ratio = (HG_effective_size * 2) / area_width * 100;
fprintf('HG(%d,%d) 유효 크기: %4.2f mm\n', HG_m, HG_n, HG_effective_size * 2 * 1000);
fprintf('빔이 차지하는 영역: %4.1f%%\n', beam_ratio);
if beam_ratio < 60
    fprintf('✓ 빔 크기 적절 (60%% 미만)\n');
else
    fprintf('✗ 경고: 빔이 너무 큼 (영역 확대 필요)\n');
end
fprintf('\n');

fprintf('========================================\n\n');

% 나머지 코드 계속...

%SIMULATION CONSTRAINTS
%Angle-space filter. Only propagate angles less than kSpaceFilter*(the
%maximum angle supported by the simulation. Which would in turn be given by
%the pixel size)
%e.g. 0.5 means only half the possible angle-space is used. Limiting angle
%space encourages solutions which are high-bandwidth, have low scatter,
%smooth and don't accidently wrap-around the edge of the simulation.
% 시뮬레이션이 지원하는 최대 각도랑 k값 곱해서 작은거 진행시키기
% k가 0.5면 절반의 각도만 사용
% wrap-around, 각도가 커서 계산영역 밖으로 나간 빛이 다시 계산에 영향을
% 미치는 현상을 방지.
% 각도를 좁힌다(iris나 pinhole처럼 작용)
% 0.5로 설정하면 에너지 전달 잘되고, 산란 적고, 매끄러움이 좋음
kSpaceFilter = 1;

%A small offset that is added to the mask just before the phase-only is
%taken. This discourages the simulation from phase-matching low-intensity
%parts of the field, and encourages solutions which are higher-bandwidth,
%smoother and with less scatter. The Nx.*Ny.*modeCount normalization tries
%to keep the value consistent even if the resolution or number of modes is
%changed.
% 마스크에 전체적으로 offset(약한빛)깔아주기
% 시뮬레이션이 약한 빛에 phasematching 과도하게 많이 하는 것 방지
% 중심부에 계산 집중되도록 만들기
% offset의 값을 해상도(N)과 모드수로 나눠서 normalization.
% update mask에 할당.
maskOffset = sqrt(1e-3./(Nx.*Ny.*modeCount));

%Force the masks to be symmetric (top half is the same as bottom half of
%mask)
% 위아래 대칭 만들기, updatemask 안에 들어있음
%symmetricMasks = 1;
symmetricMasks = 0;

%Setup mask Cartesian co-ordinates/
%0.5 pixel offset makes the problem symmetric in x and y
% blurring해서 Nx,Ny = 64.
% 1:N으로 list 만들고 전체 개수의 반틈 빼면 list 양 끝 값이
% 1차이 나서 0.5 뺴서 대칭으로 만들어주기.
% -31.5, -30.5, ... -0.5, 0.5, ... 30.5, 31.5
% 거기다가 pixelsize(um)곱해서 길이 단위 넣어주기

% meshgrid로 x축 y축으로 2차원 좌표 만들어주기(X는 옆으로, Y는 밑으로 복사)
% X도, Y도 각각 64X64 행렬 제작해서 X와 Y에 해당되는 값 찾을 수 있음
% Nx, Ny는 실제 물리적인 픽셀의 크기를 곱한 물리량
% X를 Ny로 저장한 이유는 컴퓨터에서 행렬을 읽을때 f[row,column]이라서
% f[y,x], 세로, 가로로 읽음 그래서 y위치에 X로 쓰고 Ny 집어넣음
% 근데 그럼 Y로 쓰고 Ny로 집어넣지 왜 그랬지..
X = ((1:Nx)-(Nx./2+0.5)).*pixelSize;
Y = ((1:Ny)-(Ny./2+0.5)).*pixelSize;
[X Y] = meshgrid(X,Y);

%Create the HG-modesuik
disp('Generating output basis...');

%Convert to polar-coordinates and rotate by 45degrees
% Cartesian <-> Polar 변환하면서 빔 자체(좌표계 자체)를 45도 돌리기
% HG -> LG 할떄 45도 돌아간 경우 astigmatism 주기만 하면 잘 변환됨. 미리 바꾸기
[TH R] = cart2pol(X,Y);
% [X0 Y0] = pol2cart(TH-pi/4,R);
[X0 Y0] = pol2cart(TH,R);

%Generate a set of HG modes up to mode-group maxMG
% X0, Y0 틀어진 좌표계에서 나오는 MFD를 가진 목표하는 HG 만들고 MODES에 저장
% [MODES,M,N, MODES_TOTAL] = generateBasisHG(maxMG,X0,Y0,MFDout);
% 대신에 원하는 허밋 만들게 하기
target_m = 3;
target_n = 3;
[HG] = HGmodeMFD(X0,Y0,MFDout,target_m,target_n);
MODES = zeros(modeCount, Ny, Nx, 'single');
MODES(1,:,:) = HG;

%Create the SMF spot array
disp('Generating input basis...');

%Load the x,y coordinates of each spot from file
%load('ARRAY_465a.mat');
% 대신에 가우시안 하나만 사용하기
x = 0;
y = 0;

%Just take the number of spots we're using in this simulation
% ARRAY_465a.mat에서 데이터 가져오기
% 210개짜리 가로위치 x, 세로위치 y 가져와서 저장하기 modecount 210번째까지
% x = [0, -5, 0, 5, -10, -5, 0, 5, 10], y = [0, 5, 5, 5, 10, 10, 10, 10, 10]과 같이 가져오기
% x = x(1:modeCount);
% y = y(1:modeCount);

%array specifing the z-axis (offset to the first plane)
% X는 64X64 가로에 대한 데이터. ones로 전부 1로 바꿈
% 64x64짜리 z에 대한 행렬 만들기
% 거기에 처음 거리 곱해서 맨 처음 가는 SLM의 phase 평면거울처럼 만들기
Z = ones(size(X)).*arrayDistToFirstPlane;

%Calculate all spots at positions (x,y) using the co-ordinate system
%(X,Y,Z), at the specified wavelength (lambda)
% 맨 처음으로 가는 Gaussian 계산하기, 전기장 수식 저장
[SPOTS SPOTS_TOTAL] = fibreArrayXYZ(x,y,Z,X,Y,MFDin,lambda);


%Print-out how much memory you're going to need for all the fields (every
%mode at every plane, in both directions).
% 숫자 하나당 8byte 필요, 1024 세번 나눠서 GB로 바꿔서 할당량 말해주기
memoryRequiredGB = (2.*planeCount.*modeCount.*Nx.*Ny.*8)./(1024.^3);
fprintf('This simulation requires over %3.3f GB of RAM\n',memoryRequiredGB);

%Allocate all the fields (both directions, every plane, every mode, pixels
%x ,pixels y)
% 필요한 공간만큼의 빈 파일 만들어놓기
% forward 1, backward 2로 2가지 좌표
% 플레인 수 plane count 7, 모드수 modecount 210, 픽셀 Nx 64, Ny 64만큼의 좌표
% 제일 큰 빈 공간 만들어놓기
% single: single precision, 소수점 잘라서 계산하기. 메모리 절약
FIELDS = zeros(2,planeCount,modeCount,Ny,Nx,'single');

%Allocate all masks. Here set to blank phase, but these could be any
%initial state you wish. e.g. lens-like masks
% 전부 1로 할당된 마스크로 초기 설정. 평면거울
% 7X64X64 3D Matrix로 MASKS 설정
MASKS = ones(planeCount,Ny,Nx,'single');

%% 

%If we're viewing the mask from the paper. Load that mask set, and
%interpolate it to the current resolution (if using downsampling)
% 논문에 나온 마스크 보기. 1로 설정되면 if문 구동
% 미리 찍어놓은 데이터 덮어씌우기
if (viewMaskFromPaper)

    load('C:\Users\user\Desktop\LG sorter\SupplementalInformation - 복사본\Package\PhaseMasks\210\HG210_PLUTOII.mat','MASKS');
    MASKS = conj(MASKS);
    s = size(MASKS);
    maskCount = s(1);

    MASKS0 = zeros(s(1),s(3),s(2),'single');
    for maskIdx=1:maskCount
        MASKS0(maskIdx,:,:) = squeeze(MASKS(maskIdx,:,:)).';
    end
    MASKS = MASKS0;
    
    if (downsample>1)
        s = size(MASKS);
        maskCount = s(1);
        MASKS0 = zeros(s(1),Ny,Nx,'single');
        for maskIdx=1:maskCount
            MASK = squeeze(MASKS(maskIdx,:,:));
            MASKr = real(MASK);
            MASKi = imag(MASK);
            MASKr = imresize(real(MASK), [Ny, Nx]);
            MASKi = imresize(imag(MASK), [Ny, Nx]);
            MASKS0(maskIdx,:,:) = MASKr+1i.*MASKi;
        end
        MASKS = MASKS0;
    end
end

%% 

%the coupling between the input and output modes. Only approximate once a
%kSpaceFilter<1 is used as not all power is propagated from plane-to-plane in
%that case.
% 커플링 값. 얼마나 잘 겹쳤는가?
% kSpacefilter 치면 파워가 깎여나가기 때문에 효율이 좀 더 크게 계산됨. 고려
% 100X210 행렬로 저장해서 전부 0으로 저장. coupling의 초기값은 0.
coupling = zeros(iterationCount,modeCount);

%The transfer function of free-space. This is used to propagate from
%plane-to-plane
%size(lambda)
% 한 플레인에서 다음 플레인로 가는데까지 Free space 회절하는 거 계산
% Tranfer Function H
H0 = transferFunctionOfFreeSpace(X,Y,planeSpacing,lambda);

%Filter the transfer function. Removing any k-components higher than
%kSpaceFilter*k_max.
% max(R)은 각 column에서 가장 큰 거, 한번더 max()하면 그 중에서 제일 큰 거.
% R은 SLM 픽셀 공간 중 가장 멀리 있는 곳까지의 반지름값
% R이라는 각도가 kspacefilter랑 계산영역 한계치의 곱보다 
% 작으면 1(통과) 크면 0(막힘), lowpassfilter 역할
% 완전한 Tranfer Function of Free Space 만들기
maxR = max(max(R));
H = H0.*(R<(kSpaceFilter.*maxR));

%Initialise fields
%Put the spots as the field in the first plane travelling forward
% 빈 공간에다가 가우시안 spots 배치하기 1(forward)의 빛을 1(처음 마스크)에. 
FIELDS(1,1,:,:,:) = SPOTS;
%Put the HG-modes as the field in the last plane travelling backward
% 빈 공간에다가 목표로 하는 HG 배치하기 2(backward)의 빛을 planecount(마지막)에.
FIELDS(2,planeCount,:,:,:) = MODES;

%% 

%Setup the initial fields at each plane in each direction...

%Setup forward propagation
%Index used to pick off the FIELD in this direction
% directionIdx가 1이라는건 forward라는 뜻
directionIdx = 1;

%Transfer function of free-space (H)
% 아까 완성한 H를 h로 두기
h = H;

% 플레인 개수 7개니까 도중에 6번 튕김
% 근데 그러면 마지막에 HG 나오는데 이거 괜찮은거냐 전파되면 회절되지않냐
% -> 바보야 HG eigen function이잖아 MFD 값 조정하고 렌즈써서 카메라에 넣으삼
for planeIdx=1:(planeCount-1)

    %Conjugate of the mask in this plane. Whether to conjugate or not just
    %depends on how you've set up all the conjugates, fields and overlaps
    %throughout the simulation. Main thing is to be consistent throughout.
    % Masks의 plane index번째의 64x64 전부 가져와서
    % squeeze해서 1x64x64를 64x64로 만들어서 2차원으로 만들기
    % phase만 보기 위해서 복소수 값에 angle씌워주기 (지금은 초기 세팅이라 의미 X)
    % exp 함수로 계산 준비하기, forward를 (-)부호로 세팅
    % 최종 64x64를 Mask로 저장
    MASK = exp(-1i.*angle(squeeze(MASKS(planeIdx,:,:))));

    %For every mode.
    % 1번부터 210번 모드까지 계산
    for modeIdx=1:modeCount

        %Get the field of this mode in this plane
        % directionIdx가 1이니까 forward, planeIdx 위에서 주어짐
        % modeIdx 210개에 따라서 1x1x1x64x64 픽셀 저장하기
        % squeeze로 64x64 픽셀 필드로 저장
        field = squeeze(FIELDS(directionIdx,planeIdx,modeIdx,:,:));

        %Apply the mask
        % Mask값, 위상 곱해주기
        % 초기 값이라 큰 의미 X
        field = field.*MASK;

        %Propagate it to the next plane
        % free space propagation plane to plane 거리만큼 계산
        % H0이 아니라 h로 다듬은 값으로.
        field = propagate(field,h);

        %Store the result
        % 1(forward)가 두번째 plane에 도착한 상태. planeIdx+1
        % 그때의 값을 다음 필드에 1x1x1x64x64로 저장 1->2
        FIELDS(directionIdx,planeIdx+1,modeIdx,:,:) = field;
    end
end

%Setup backwards field
%Index used to pick off the FIELD in this direction
directionIdx = 2;

%Travelling backwards so the transfer function of free-space is conjugate
%(-z). Again, what is and isn't conjugated just depends on the conventions
%you've chosen, but will have to be consistent throughout for it to work.
% transfer function을 거꾸로 해서 backward(-z)를 h로 저장
h = conj(H);

% 7번 plane부터 2번plane까지 6번 튕김
for planeIdx=planeCount:-1:2

    %The phase of the mask in this plane
    % 같은 과정, backward를 (+) 부호로
    MASK = exp(1i.*angle(squeeze(MASKS(planeIdx,:,:))));
    %For every mode in this direction
    for modeIdx=1:modeCount
        field = squeeze(FIELDS(directionIdx,planeIdx,modeIdx,:,:));
        %Apply the mask
        field = field.*MASK;

        %Propagate backwards to the previous plane
        % h는 conjugate tranfer function
        field = propagate(field,h);

        %Store the result
        % 값 저장 1x1x1x64x64, 7->6번째 플레인
        FIELDS(directionIdx,planeIdx-1,modeIdx,:,:) = field;
    end
end

%% 

%All the fields are initialised now. Technically we didn't need to setup
%the forward direction as we'll be starting from the first plane and 
%re-calculating that in the first iteration.

%Time to iterate through and update the masks so attempt to phase-match all
%modes propagating in both directions.
% interationcount만큼, 100번만큼 반복하기
for i=1:iterationCount
    
    %Propagate from first plane to last plane
    % tranfer function h로 두고 freespace propagation
    h = H;
    directionIdx=1;
    for planeIdx=1:(planeCount-1)

        %Update the mask (see seperate script updateMask.m)
        % ~는 not이라는 뜻, 즉 0이면 if문 구동, 마스크 업데이트
        if (~viewMaskFromPaper)
            updateMask;
        end

        %Take the conjugate phase of the mask in this plane
        % 맨 처음 마스크부터 다시 계산
        % 첫번째 updatemask한 거를 Mask에 저장하기
        % MASKS에 저장된 exp형태의 것을 angle로 바꿔서
        % MASK에 exp형태로 저장
        % 근데 dMASK에는 forward - backward 형태인데
        % forward + MASK = backward이려면
        % forward + (-(forward - backward)) = backward이라서
        % forward - dMASK로 계산해줌
        MASK = exp(-1i.*angle(squeeze(MASKS(planeIdx,:,:))));
        
        %For every mode in the forward direction
        % mode 1부터 210까지
        % field를 64x64로 줄이고
        for modeIdx=1:modeCount
            field = squeeze(FIELDS(directionIdx,planeIdx,modeIdx,:,:));

            %Apply the mask
            % 그 field에 업뎃한 마스크 곱해서 SLM에 충돌
            field = field.*MASK;

            %Progagate to the next plane
            % 하고나서 free space propagation
            field = propagate(field,h);

            %Store the result
            % 그 다음 plane에서 FIELDS로 저장해놓기
            FIELDS(directionIdx,planeIdx+1,modeIdx,:,:) = field;
        end
    end
    
    %Propagate backwards from last plane to first plane
    %Propagating backwards so conjugate transfer function
    % transfer function h를 거꾸로 보내니까 conjugaion
    % 역방향이라는 index, directionIdx=2
    % 7->2까지의 plane으로 전파
    h = conj(H);
    directionIdx=2;
    for planeIdx=planeCount:-1:2
        %Update the mask (see seperate script updateMask.m)
        % 전파한 field랑 역전파되는 field랑 conjugation해서 dmask에 놔둔다음
        % mask - dmask해서 update하기
        if (~viewMaskFromPaper)
            updateMask;
        end
        %the phase of the mask for this plane
        % update한거 저장
        MASK = exp(1i.*angle(squeeze(MASKS(planeIdx,:,:))));
        %For every mode...
        % 210개 모드 전부에다가 64x64로 간략하게 하고
        for modeIdx=1:modeCount
            field = (squeeze(FIELDS(directionIdx,planeIdx,modeIdx,:,:)));
            %Apply the mask
            % 빛을 업뎃한 마스크에 부딪히고
            field = field.*(MASK);
            %Propagate backwards to previous plane
            % 빛 진행시키고 freespacepropagation
            field = propagate(field,h);
            %Store the result
            % 진행시킨 빛 다음 plane에 대기시키기
            FIELDS(directionIdx,planeIdx-1,modeIdx,:,:) = (field);
        end  
    end
    %Graph the fields and masks every graphIterations passes
    % mod는 나머지 구해주기, graphInterations = 10
    % i를 10으로 나눠서 나머지가 0이면(10번쨰마다)그래프 띄우기
    % figure2에 업데이트하기
    if (mod(i,graphIterations)==0)
        graphFields;
        drawnow;
    end
     
end

%Final error calculation

%Use the un-filtered transfer function of free-space (the entire
%angle-space)
h = H0;
%Propagate from the first plane to the last plane in the forward direction
directionIdx = 1;
for planeIdx=1:(planeCount-1)
    %Conjugate phase of the mask in this plane.
    MASK = exp(-1i.*angle(squeeze(MASKS(planeIdx,:,:))));
    %For every mode
    for modeIdx=1:modeCount
        field = squeeze(FIELDS(directionIdx,planeIdx,modeIdx,:,:));
        %Apply mask
        field = field.*MASK;
        %Propagate to next plane
        field = propagate(field,h);
        %Store the result
        FIELDS(directionIdx,planeIdx+1,modeIdx,:,:) = field;
    end
end

%Matrix of coupling every mode in, to every mode out
couplingMatrix = zeros(modeCount,modeCount);

%For every mode in
for modeIdx=1:modeCount
    %get the conjugate field in the forward direction at the l0ast plane
    fieldIn = conj(squeeze(FIELDS(1,planeCount,modeIdx,:,:)));
    %Apply the phase mask to the field
    fieldIn = fieldIn.*squeeze(exp(1i.*angle(MASKS(planeCount,:,:))));
    %For every mode out
    for modeIdy=1:modeCount
        %get the field in the backward direction at the last plane
        fieldOut = squeeze(FIELDS(2,planeCount,modeIdy,:,:));
        %Calculate the overlap integral between the two (fieldIn already
        %conjugated)
        couplingMatrix(modeIdx,modeIdy) = sum(sum(fieldIn.*fieldOut));
    end
end

% WFM 코드 끝에 추가:
save('MY_OPTIMIZED_MASKS.mat', 'MASKS', 'planeSpacing', ...
     'lambda', 'MFDin', 'rayleigh_factor', 'pixelSize');


%{
%% Fidelity 계산 (전파 후 비교)

fprintf('\n');
fprintf('========================================\n');
fprintf('===     Fidelity Analysis Results    ===\n');
fprintf('========================================\n\n');

%% 0. w0 정의 (MFDout 사용)
if exist('MFDout', 'var')
    w0 = MFDout / 2;  % MFD → beam waist radius
    fprintf('Using w0 = MFDout/2 = %.3f mm\n\n', w0*1e3);
elseif exist('w0', 'var')
    fprintf('Using existing w0 = %.3f mm\n\n', w0*1e3);
else
    w0 = 1e-3;  % 기본값: 1mm
    fprintf('Warning: w0 not defined, using default w0 = 1 mm\n\n');
end

%% 1. Forward 출력 필드 계산 (마지막 plane 통과 후 전파)
if extraPropDistance_fwd == 0
    H_extra_fwd = H;
else
    H_extra_fwd = transferFunctionOfFreeSpace(X, Y, extraPropDistance_fwd, lambda);
    H_extra_fwd = H_extra_fwd .* (R < (kSpaceFilter .* maxR));
end

MASK_last = exp(-1i .* angle(squeeze(MASKS(planeCount, :, :))));
forwardField_propagated = single(zeros(size(squeeze(FIELDS(1, planeCount, 1, :, :)))));

for modeIdx = 1:modeCount
    field = squeeze(FIELDS(1, planeCount, modeIdx, :, :));
    field = field .* MASK_last;
    field = propagate(field, H_extra_fwd);
    forwardField_propagated = forwardField_propagated + field;
end

%% 2. Backward 출력 필드 계산 (첫 plane 통과 후 전파)
if extraPropDistance_bwd == 0
    H_extra_bwd = conj(H);
else
    H_extra_bwd = conj(transferFunctionOfFreeSpace(X, Y, extraPropDistance_bwd, lambda));
    H_extra_bwd = H_extra_bwd .* (R < (kSpaceFilter .* maxR));
end

MASK_first = exp(1i .* angle(squeeze(MASKS(1, :, :))));
backwardField_propagated = single(zeros(size(squeeze(FIELDS(2, 1, 1, :, :)))));

for modeIdx = 1:modeCount
    field = squeeze(FIELDS(2, 1, modeIdx, :, :));
    field = field .* MASK_first;
    field = propagate(field, H_extra_bwd);
    backwardField_propagated = backwardField_propagated + field;
end

%% 3. 목표 HG33 필드 (같은 거리만큼 전파)
targetField_HG33 = hermiteGaussian(X, Y, 3, 3, w0);
targetField_propagated = propagate(targetField_HG33, H_extra_fwd);

%% 4. Fidelity 계산
targetPower = sum(abs(targetField_propagated(:)).^2);
forwardPower = sum(abs(forwardField_propagated(:)).^2);

overlap_complex = sum(sum(conj(targetField_propagated) .* forwardField_propagated));
efficiency = abs(overlap_complex)^2 / (targetPower * forwardPower);

fprintf('Mode Conversion Efficiency (α²): %.2f%%\n', efficiency * 100);
fprintf('Target Power:  %.4e\n', targetPower);
fprintf('Forward Power: %.4e\n', forwardPower);
fprintf('|Overlap|:     %.4e\n', abs(overlap_complex));
fprintf('\n');
fprintf('========================================\n\n');

%}

%Done. Happy moding.
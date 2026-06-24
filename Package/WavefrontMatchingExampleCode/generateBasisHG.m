% 좌표마다 허밋 다르게 만드는건데 필요없삼

% X0, Y0는 45도 돌아간 X,Y
% maxMG는 맥시멈 모드 그룹, 총 20개(20줄)
% MFDout은 HG의 MFD
% [MODES,M,N, MODES_TOTAL] = generateBasisHG(maxMG,X0,Y0,MFDout);

function [MODES,M,N,TOTAL] = generateBasisHG(maxMG,X,Y,mfd)

%Create a basis of HG modes up to mode-group maxMG
% 이거 절댓값은 왜 하는지 모르겠네 어차피 양수인데
maxMG = abs(maxMG);

%Setup the pixel dimensions given the X-coordinate system specified
% 이거도 원래는 반대인데 64x64 같아서 오류 X
% s = size(X);
% Nx = s(1);
% Ny = s(2);
[rows, cols] = size(X);

%Total number of modes to generate
% 210개 modecount
modeCount = sum(1:maxMG);

%M and N indicies for each mode
% 0으로 채워진 거 1x210으로 만들기, 32비트로
M = zeros(1,modeCount,'single');
N = zeros(1,modeCount,'single');

%Field for each mode
% modes에 210x64x64 0으로 채워서 만들기, 32비트로
% MODES = zeros(modeCount,Nx,Ny,'single');
MODES = zeros(modeCount, rows, cols, 'single');

%Summary. Sum of the total intensity of all modes
% 64x64 0으로 채우기
% TOTAL = zeros(Nx,Ny,'single');
TOTAL = zeros(rows, cols, 'single');

%Current mode index
% 모드 인덱스 idx, mgIdx는 사용하면서 리셋됨
idx=1;

%for each mode-group
% 1부터 20까지
for mgIdx=1:maxMG

    %zero-based index of the mode-group
    % 해당하는 mode group idx는 n+m이고 이 정의에서 0부터 시작이니까 1 빼기
    mgIDX = mgIdx-1;

    %For every mode in this group (there will be mgIdx of them)
    % 1부터 해당하는 mgIdx까지
    for modeIdx=1:mgIdx

        %m+n should equal mgIDX.
        %Go through each m,n combo in this group starting with max m
        % m쪽이 x축, n쪽이 y축
        % mgIdx=3, m=2,1,0 n=0,1,2
        m = mgIDX-(modeIdx-1);
        n = mgIDX-m;

        %Calculate this HG(m,n) mode
        % 인덱싱마다 HG 뽑아내기
        % 64x64로 허밋 가우시안 뽑아내기
        [MODE] = HGmodeMFD(X,Y,mfd,m,n);

        %Store the resulting field
        % MODES에다가 구한 허밋가우시안 인덱스마다 저장하기
        % MODES = zeros(modeCount,Nx,Ny,'single');
        % 모드 인덱스, idx마다 64x64 전부 해서 MODES에 저장
        MODES(idx,:,:) = MODE;

        %Store the m,n index of this mode
        % 그때의 m,n값 모드 인덱스마다 저장하기
        M(idx) = m;
        N(idx) = n;

        %Add the intensity of this mode to the summary intensity
        % TOTAL에 intensity 누적해서 더하기
        TOTAL = TOTAL+abs(MODE).^2;

        %Increment mode index
        % 모드 인덱스 하나 늘리기
        idx=idx+1;
    end
end
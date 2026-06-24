% MSK, plane마다 초기화해서 새로운 mask 깎기
% MASK, 업데이트 하기 전의 mask
% MASKS, mask 7장 전부 포함한 mask
% fields(directionIdx,planeIdx,modeIdx,Y pixel,X pixel)
% Masks(planeIdx,Y pixel,X pixel)

%The phase of the current mask in this plane
% MASK, 업데이트 하기 전의 mask
MASK = exp(1i.*angle(squeeze(MASKS(planeIdx,:,:))));

%What will become the new mask
% MSK, plane마다 초기화해서 새로운 mask 깎기
MSK = 0;

%For every mode..
for modeIdx=1:modeCount

    %Field in the forward direction
    % squeeze로 1x1x1x64x64를 64x64로 저장 (gaussian)
    fieldForward  = (squeeze(FIELDS(1,planeIdx,modeIdx,:,:)));

    %Conjugate of the field in the backward direction
    % backward 위에랑 똑같이 저장 conjugate해서 (Hermite Gaussian)
    fieldBackward = conj(squeeze(FIELDS(2,planeIdx,modeIdx,:,:)));

    %Calculate the total power of the field in forward and backward
    %directions. Used for normalizing, particularly if the k-space filter
    %is discarding a lot of power.
    % absolute로 전기장 진폭 구하기, 제곱해서 인텐시티 구하기
    % sum 한번해서 세로줄 다 더하기 sum 두번해서 나온거 다 더해서 숫자 하나로
    % 총 파워 구해준 것, 이 값으로 normalization
    pwrForward = sum(sum(abs(fieldForward).^2));
    pwrBackward = sum(sum(abs(fieldBackward).^2));
    
    %The spatial overlap of the forward and backward fields normalized to
    %their total power
    % overlap 계산해주기
    % exp함수로 계산하니까 위상이 겹치면 exp(0)=1로 제일 커지게 됨(점수)
    % Local overlap 64x64
    dMASK = (fieldForward.*fieldBackward)./sqrt(pwrForward.*pwrBackward);

    %Remember the coupling between forward and backward (total power of
    %overlapped fields, dMask)
    % 64x64 dMask 안에 저장되어있는 일종의 overlap 점수(높을수록 좋음)가
    % 다 더해서 제곱하면 1보다 작은 어떤 숫자가 나옴(normalized)
    % coupling(interationIdx,modeIdx)
    coupling(i,modeIdx) = abs(sum(sum(dMASK))).^2;

    %Take the overlap of our new mask component dMASK with the old MASK.
    % 잘맞는 정도 점수(dMASK)랑 기존의 MASK를 곱해서 64x64 행렬 만들고
    % 그거를 하나의 값으로 만들어서 offset으로 사용함
    % Global coupling overlap
    dPhi = sum(sum(dMASK.*conj(MASK)));

    %boost can be changed to adjust the weight of each modal component to
    %the superposition used to make the mask. Can be used to minimise
    %differences in coupling between modes. Particularly relevant the more
    %modes there are, as each individual mode contributes only a small
    %amount to the overall insertion loss of the device, hence it becomes
    %easy for 1 mode to be neglected for relatively minor improvements to
    %all the other modes.
    % boost값 조정해주면 보정값 커져서 안보이는 모드 보이게 해줌
    boost = 1;

    %Try to add this dMASK component so that it constructively interfers
    %with whatever the existing MASK is.
    % dPhi에 저장된 복소수 값은 amlitude랑 phase 동시에 있는데 그 중에
    % angle(phase)만 뽑아서 반대(-i)로 곱해줘서 영점 조절해주기
    % 각도(phase) 틀어진 만큼 빼주기!!!!!!!!!!!!!!!!
    % 코사인 주기 맞춰주기
    MSK = MSK+dMASK.*exp(-1i.*angle(dPhi)).*boost;
end

%If the symmetry constraint is in place, force the mask to be symmetric
% symmetricmasks=1이면 y축 end부터 -1씩 1까지, x축은 그대로 놔두고 불러와서
% 원래의 값에서 뒤집어진 값. 그걸 원래 값이랑 더해 나누기 2하면 위 아래 sym.
if (symmetricMasks)
    MSK = (MSK+MSK(end:-1:1,:))./2.0;
end

%Store this mask, plus the maskOffset which is used to discourage
%phase-matching of low-intensity (scattered) light, and promote smooth
%solutions.
% maskoffset 더해서 과도한 계산 방지
% Masks에 새로 계산한 Msk 저장하기
% MASKS, mask 7장 전부 포함한 mask
MASKS(planeIdx,:,:) = (MSK)+maskOffset;



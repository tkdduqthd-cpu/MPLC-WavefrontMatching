% Angular Spectrum Method
% F.T.할때 shift해서 계산하기
% F.T.하고 H0(transfer fn.)곱하고 다시 F.T.해서 돌려놓기

function [f] = propagate(f,H0)
    %Convert real-space field, to k-space field
    F = fftshift(fft2(fftshift(f)));
    %Apply the transfer function of free-space
    % H0 = transferFunctionOfFreeSpace(x,y,dz,lambda)
    % 그냥 freespace propagation임 푸리에 트랜스폼 써서 더 빠르게 하려고 만든거
    % fft해서 transferFunction 곱해서 진행시키기
    F = F.*H0;
    %Convert k-space field back to real-space
    f = fftshift(ifft2(fftshift(F)));
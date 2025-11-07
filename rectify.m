clear;clc;
%======== 加载数据 ==============
load('param.mat');
data = rgb2gray(imread('data.bmp'));
L = data(:,1:640);
IL_rect = zeros(480,640);
IR_rect = zeros(480,640);
R = data(:,641:1280);
%figure;imshowLine(data,50,4);
%======== 求解共同内参(可优化)  ==============
A = (A1+A2)/2;
% fx  0  u0
% 0   fy v0
% 0   0   1
%========= 求解左右目的矫正矩阵 RL RR ==============
R_half = rodrigues(Rvec/2);% R_half' = R_nhalf
R_nhalf = rodrigues(-Rvec/2);
e1 = T/norm(T);
e2 = cross([0 0 1]',T)/norm(cross(T,[0 0 1]'));
e3 = cross(e1,e2);
R_rect = [e1';e2';e3'];
RL = R_rect*R_half;
RR = R_rect*R_nhalf;
%========= 矫正图像 ==============
%=== 矫正左目 ===
for i=1:480
    for j=1:640
        P_pix = [j;i;1];
        %==== 像素坐标系转相机坐标系 ===
        P_cam = inv(A)*P_pix;
        %==== 左目 极线（双目）矫正 ===
        P_cam_rect = RL'*P_cam;
        %==== 齐次坐标归一化 ===
        x_cam_rect = P_cam_rect(1)/P_cam_rect(3);
        y_cam_rect = P_cam_rect(2)/P_cam_rect(3);
        %==== 畸变矫正 ===
        r2 = x_cam_rect^2+y_cam_rect^2;
        x_cam_rect_undistort = 2*DS1(3)*x_cam_rect*y_cam_rect+...
            DS1(4)*(r2+2*x_cam_rect^2)+...
            x_cam_rect*(1+DS1(1)*r2+DS1(2)*r2^2);
        y_cam_rect_undistort = DS1(3)*(r2+2*y_cam_rect^2)+...
            2*DS1(4)*x_cam_rect*y_cam_rect+...
            y_cam_rect*(1+DS1(1)*r2+DS1(2)*r2^2);
        %========= 转到像素坐标系 ==========
        x_pix_rect_undistort = x_cam_rect_undistort*A1(1,1)+A1(1,3);
        y_pix_rect_undistort = y_cam_rect_undistort*A1(2,2)+A1(2,3);
        %========= 插值(可优化) ==========
        if( x_pix_rect_undistort>=1 && x_pix_rect_undistort<=640 &&...
                y_pix_rect_undistort>=1 && y_pix_rect_undistort<=480)
        IL_rect(i,j) = L(round(y_pix_rect_undistort),round(x_pix_rect_undistort));
        end
    end
end

%=== 矫正右目 ===
for i=1:480
    for j=1:640
        P_pix = [j;i;1];
        %==== 像素坐标系转相机坐标系 ===
        P_cam = inv(A)*P_pix;
        %==== 左目 极线（双目）矫正 ===
        P_cam_rect = RR'*P_cam;
        %==== 齐次坐标归一化 ===
        x_cam_rect = P_cam_rect(1)/P_cam_rect(3);
        y_cam_rect = P_cam_rect(2)/P_cam_rect(3);
        %==== 畸变矫正 ===
        r2 = x_cam_rect^2+y_cam_rect^2;
        x_cam_rect_undistort = 2*DS2(3)*x_cam_rect*y_cam_rect+...
            DS2(4)*(r2+2*x_cam_rect^2)+...
            x_cam_rect*(1+DS2(1)*r2+DS2(2)*r2^2);
        y_cam_rect_undistort = DS2(3)*(r2+2*y_cam_rect^2)+...
            2*DS2(4)*x_cam_rect*y_cam_rect+...
            y_cam_rect*(1+DS2(1)*r2+DS2(2)*r2^2);
        %========= 转到像素坐标系 ==========
        x_pix_rect_undistort = x_cam_rect_undistort*A2(1,1)+A2(1,3);
        y_pix_rect_undistort = y_cam_rect_undistort*A2(2,2)+A2(2,3);
        %========= 插值(可优化)  ==========
        if( x_pix_rect_undistort>=1 && x_pix_rect_undistort<=640 &&...
                y_pix_rect_undistort>=1 && y_pix_rect_undistort<=480)
        IR_rect(i,j) = R(round(y_pix_rect_undistort),round(x_pix_rect_undistort));
        end
    end
end
imshowLine(uint8([L R]),50,4);
figure;imshowLine(uint8([IL_rect IR_rect]),50,4);
imwrite(uint8(IL_rect),'L.bmp');
imwrite(uint8(IR_rect),'R.bmp');

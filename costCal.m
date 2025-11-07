clear;clc;
%======== 数据的加载 ========
L = rgb2gray(imread('C:\Users\35734\Desktop\新FPGA\rectified_left_valid.png'));
R = rgb2gray(imread('C:\Users\35734\Desktop\新FPGA\rectified_right_valid.png'));
[H,W]=size(L);
%======== 参数设定 ==========
MAX_DISP = 64;
WSIZE = 5;
%========= 变量声明 =========
cost_vec = zeros(1,MAX_DISP);
cost_volume = zeros(H,W,MAX_DISP);
disp = zeros(H,W);
%========= 计算 =============
for i=1:H
    fprintf('process : %f\n', i*100/H);
    for j=1:W
        if(i+WSIZE<=H && j+WSIZE<=W &&j-MAX_DISP>=1)
            win_L = L(i:i+WSIZE-1,j:j+WSIZE-1);
            census_L = census(win_L);
            %====== 视差搜索 ==========
            o=1;
            for k = j-MAX_DISP:j-1
                win_R = R(i:i+WSIZE-1,k:k+WSIZE-1);
                census_R = census(win_R);
                cost_vec(o)=sum(sum(xor(census_L,census_R)));
                o = o+1;
            end
            cost_volume(i,j,:) = cost_vec;
            cost_vec = fliplr(cost_vec);
            [~,min_index]=min(cost_vec);
            disp(i,j)= min_index(1)*255/MAX_DISP;
        end
    end
end
save('cost_data_L.mat','cost_volume','L','-v7.3');
% figure;imshow(L);
% figure;imshow(R);
figure;imshow(uint8(disp));
imshow(uint8(medfilt2(disp,[3 3])));
colormap(hsv)
% figure;


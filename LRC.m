clear;clc;
%========= 数据加载 =======
L=imread('disp_L.png');
R=imread('disp_R.png');
disp_aggr_L=L;
disp_aggr_R=R;
[H,W]=size(L);
D=75;
%========= 参数定义 =======
T = 21;
WSIZE_H=5;
%========= 变量定义 =======
disp_lrc = zeros(H,W);
%======== 计算 ============
for i=1:H
    for j=1:W
        if(j>D&&j<W-D)
            if(j-disp_aggr_L(i,j)>=1)
                if(abs(disp_aggr_L(i,j)-disp_aggr_R(i,j-disp_aggr_L(i,j)))<T)
                    disp_lrc(i,j)=disp_aggr_L(i,j);
                else
                    disp_lrc(i,j) = 0;
                end
            end
        end
    end
end
figure;imshow(uint8(disp_lrc*255/D))






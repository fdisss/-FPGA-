clear;clc;
%======== 加载数据 =========
load('aggr_data_L.mat');
[H,W,D]=size(aggr_volume_L);
%========== 参数设置 =======
T=1;
%========== 变量定义 =======
cost_vec=zeros([1,D]);
disp_uni=zeros([H,W]);
%========== 运算 ============
for i=1:H
    for j=1:W
        cost_vec = aggr_volume_L(i,j,2:D-1);
        [min_val,min_index]=min(cost_vec);
        cost_vec(min_index)=999;
        [sec_min_val,sec_min_index]=min(cost_vec);
        if(abs(min_val-sec_min_val)<=T)
            disp_uni(i,j)=0;
        else
            disp_uni(i,j)= D-min_index;
        end        
      
    end
end


imshow(uint8(disp_uni*255/D))



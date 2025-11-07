clear;clc;
%========= 数据加载 =======
load('aggr_data_L.mat');
[H,W,D]=size(aggr_volume_L);
%========= 变量定义 =======
disp_subPix = zeros(H,W);
disp_uni = zeros(H,W);
cost_vec = zeros(1,D);
%========== 参数设置 =======
T=1;
%============================
for i= 1:H
    for j=1:W
        cost_vec = aggr_volume_L(i,j,2:D-1);
        
        [c3,d]= min(cost_vec);
        if(d-1>=1 && d+1<=D-2)
            c1 = cost_vec(d-1);
            c2 = cost_vec(d+1);
            d_ = d + (c3-c2)/(2*(c1+c2-2*c3));
            disp_subPix(i,j)=D-d_;
        else
           disp_subPix(i,j)=D-d;
        end
    end
end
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

imshow(uint8(disp_uni*255/D));
    
    
    
    
    
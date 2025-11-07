clear;clc;
%===== 加载数据 ==========
load('cost_data_L.mat');
cost_volume=cost_volume;
[H,W,D]=size(cost_volume);
%====== 参数定义 ============
P1 = 100;
P2_ = 400;
%====== 变量声明 ============
now_state_cost_vec = zeros(1,D);
last_state_cost_vec = zeros(1,D);
last_state_cost_vec_min=0;
now_state_gray = 0;
last_state_gray = 0;
cost_volume_aggr_L_R = zeros([H,W,D]);
cost_volume_aggr_R_L = zeros([H,W,D]);
cost_volume_aggr_T_B = zeros([H,W,D]);
cost_volume_aggr_B_T = zeros([H,W,D]);
disp_aggr = zeros([H,W]);
% %====== 计算 从左到右聚合 ============
for i=1:H
     fprintf('(1/4)process : %f\n', i*100/H);
    %======= j=1时 ==========
    now_state_gray = L(i,1);
    last_state_gray=now_state_gray;
    now_state_cost_vec = cost_volume(i,1,:);
    last_state_cost_vec=now_state_cost_vec;
    last_state_cost_vec_min = min(last_state_cost_vec);
    for j=2:W
        now_state_gray = L(i,j);
        now_state_cost_vec = cost_volume(i,j,:);
        min_tmp=999;
        for d=2:D-1
            T1 = last_state_cost_vec(d);
            T2 = last_state_cost_vec(d-1) + P1;
            T3 = last_state_cost_vec(d+1) + P1;
            P2 = P2_/abs(now_state_gray-last_state_gray);
            P2 = max(P1,P2);
            T4 = last_state_cost_vec_min + P2;
            cost_aggr = now_state_cost_vec(d)+min(T1,min(T2,min(T3,T4)))-...
                last_state_cost_vec_min;
            cost_volume_aggr_L_R(i,j,d)=cost_aggr;
            min_tmp = min(cost_aggr,min_tmp);
        end
        last_state_cost_vec = cost_volume_aggr_L_R(i,j,:);
        last_state_gray = now_state_gray;
        last_state_cost_vec_min = min_tmp;
    end
end
% %====== 计算 从右到左聚合 ============
% for i=1:H
%      fprintf('(2/4)process : %f\n', i*100/H);
%     %======= j=1时 ==========
%     now_state_gray = L(i,W);
%     last_state_gray=now_state_gray;
%     now_state_cost_vec = cost_volume(i,W,:);
%     last_state_cost_vec=now_state_cost_vec;
%     last_state_cost_vec_min = min(last_state_cost_vec);
%     for j=2:W
%         j_ = W-j+1;
%         now_state_gray = L(i,j_);
%         now_state_cost_vec = cost_volume(i,j_,:);
%         min_tmp =999;
%         for d=2:D-1
%             T1 = last_state_cost_vec(d);
%             T2 = last_state_cost_vec(d-1) + P1;
%             T3 = last_state_cost_vec(d+1) + P1;
%             P2 = P2_/abs(now_state_gray-last_state_gray);
%             P2 = max(P1,P2);
%             T4 = last_state_cost_vec_min + P2;
%             cost_aggr = now_state_cost_vec(d)+min(T1,min(T2,min(T3,T4)))-...
%                 last_state_cost_vec_min;
%             cost_volume_aggr_R_L(i,j_,d)=cost_aggr;
%             min_tmp = min(cost_aggr,min_tmp);
%         end
%         last_state_cost_vec = cost_volume_aggr_R_L(i,j_,:);
%         last_state_gray = now_state_gray;
%         last_state_cost_vec_min = min_tmp;
%     end
% end
%====== 计算 从上到下聚合 ============
for j=1:W
     fprintf('(3/4)process : %f\n', j*100/W);
    %======= i=1时 ==========
    now_state_gray = L(1,j);
    last_state_gray=now_state_gray;
    now_state_cost_vec = cost_volume(1,j,:);
    last_state_cost_vec=now_state_cost_vec;
    last_state_cost_vec_min = min(last_state_cost_vec);
    for i=2:H
        now_state_gray = L(i,j);
        now_state_cost_vec = cost_volume(i,j,:);
        min_tmp=999;
        for d=2:D-1
            T1 = last_state_cost_vec(d);
            T2 = last_state_cost_vec(d-1) + P1;
            T3 = last_state_cost_vec(d+1) + P1;
            P2 = P2_/abs(now_state_gray-last_state_gray);
            P2 = max(P1,P2);
            T4 = last_state_cost_vec_min + P2;
            cost_aggr = now_state_cost_vec(d)+min(T1,min(T2,min(T3,T4)))-...
                last_state_cost_vec_min;
            cost_volume_aggr_T_B(i,j,d)=cost_aggr;
            min_tmp = min(cost_aggr,min_tmp);
        end
        last_state_cost_vec = cost_volume_aggr_T_B(i,j,:);
        last_state_gray = now_state_gray;
        last_state_cost_vec_min = min_tmp;
    end
end
%====== 计算 从下到上聚合 ============
% for j=1:W
%      fprintf('(4/4)process : %f\n', j*100/W);
%     %======= i=1时 ==========
%     now_state_gray = L(H,j);
%     last_state_gray=now_state_gray;
%     now_state_cost_vec = cost_volume(H,j,:);
%     last_state_cost_vec=now_state_cost_vec;
%     last_state_cost_vec_min = min(last_state_cost_vec);
%     for i=2:H
%         i_ = H-i+1;
%         now_state_gray = L(i_,j);
%         now_state_cost_vec = cost_volume(i_,j,:);
%         min_tmp=999;
%         for d=2:D-1
%             T1 = last_state_cost_vec(d);
%             T2 = last_state_cost_vec(d-1) + P1;
%             T3 = last_state_cost_vec(d+1) + P1;
%             P2 = P2_/abs(now_state_gray-last_state_gray);
%             P2 = max(P1,P2);
%             T4 = last_state_cost_vec_min + P2;
%             cost_aggr = now_state_cost_vec(d)+min(T1,min(T2,min(T3,T4)))-...
%                 last_state_cost_vec_min;
%             cost_volume_aggr_B_T(i_,j,d)=cost_aggr;
%             min_tmp = min(cost_aggr,min_tmp);
%         end
%         last_state_cost_vec = cost_volume_aggr_B_T(i_,j,:);
%         last_state_gray = now_state_gray;
%         last_state_cost_vec_min = min_tmp;
%     end
% end
%=========== 视差计算 WTA ================
for i=1:H
    for j=1:W
        [~,min_index]=min(cost_volume_aggr_T_B(i,j,2:D-1)+cost_volume_aggr_L_R(i,j,2:D-1));
        disp_aggr(i,j) = D - min_index; 
    end
end
disp_vis = (uint8(disp_aggr*255/D));
imshow(medfilt2(disp_vis,[3 3]));
colormap(hsv)
aggr_volume_L = cost_volume_aggr_T_B+cost_volume_aggr_L_R;
% disp_aggr_L = disp_aggr;
% save('aggr_data_L.mat','aggr_volume_L','disp_aggr_L');
%% 立体匹配核心算法实现 - 简化版可视化代码
clear; clc; close all;

% 数据准备
I1 = imread('left.png');
I2 = imread('right.png');
I1_gray = rgb2gray(I1);
I2_gray = rgb2gray(I2);

%% 1. Census变换实现
fprintf('执行Census变换...\n');
census_left = census_transform(I1_gray, 5);
census_right = census_transform(I2_gray, 5);

% 可视化
figure(1);
subplot(2,2,1); imshow(I1); title('输入左图');
subplot(2,2,2); imshow(I2); title('输入右图');
subplot(2,2,3); imshow(visualize_census(census_left)); title('左图Census特征');
subplot(2,2,4); imshow(visualize_census(census_right)); title('右图Census特征');
saveas(gcf, 'census_transform_result.png');

%% 2. 代价计算与聚合
fprintf('执行代价聚合...\n');
cost_vol = compute_cost_volume(census_left, census_right, 64);
agg_cost = sgm_aggregation(cost_vol, I1_gray);

% 可视化代价聚合
figure(2);
imagesc(squeeze(agg_cost(100,:,:))');
xlabel('像素位置'); ylabel('视差'); title('聚合后代价立方体切片');
colorbar;
saveas(gcf, 'cost_aggregation_visualization.png');

%% 3. 视差计算与优化
fprintf('执行视差优化...\n');
disp_left = winner_take_all(agg_cost);
disp_right = winner_take_all(compute_cost_volume(census_right, census_left, 64));

% 左右一致性检验
[disp_lrc, mask] = lrc_check(disp_left, disp_right);
disp_final = median_filter(disp_lrc, mask);

% 可视化结果对比
figure(3);
subplot(2,2,1); imshow(disp_left, []); title('初始视差图');
subplot(2,2,2); imshow(mask); title('无效点检测');
subplot(2,2,3); imshow(disp_lrc, []); title('一致性检验后');
subplot(2,2,4); imshow(disp_final, []); title('最终视差图');
saveas(gcf, 'lrc_validation_result.png');

%% 4. 完整流程展示
figure(4);
subplot(2,3,1); imshow(I1); title('1.输入');
subplot(2,3,2); imshow(visualize_census(census_left)); title('2.Census变换');
subplot(2,3,3); imagesc(squeeze(agg_cost(150,:,:))'); title('3.代价聚合');
subplot(2,3,4); imshow(disp_left, []); title('4.初始视差');
subplot(2,3,5); imshow(mask); title('5.一致性检验');
subplot(2,3,6); imshow(disp_final, []); title('6.最终结果');
saveas(gcf, 'complete_stereo_pipeline.png');

fprintf('所有模块实现完成！\n');

%% 核心函数实现
function census = census_transform(img, wsize)
    [H,W] = size(img);
    pad = floor(wsize/2);
    img_pad = padarray(img, [pad,pad], 'replicate');
    census = zeros(H, W, wsize^2-1);
    
    for i = 1:H
        for j = 1:W
            center = img_pad(i+pad, j+pad);
            window = img_pad(i:i+wsize-1, j:j+wsize-1);
            bits = window(:) > center;
            bits(ceil(wsize^2/2)) = []; % 移除中心
            census(i,j,:) = bits;
        end
    end
end

function vis = visualize_census(census)
    [H,W,~] = size(census);
    vis = zeros(H,W);
    for i = 1:H
        for j = 1:W
            desc = squeeze(census(i,j,:));
            vis(i,j) = sum(desc .* (2.^(0:length(desc)-1)'));
        end
    end
    vis = mat2gray(vis);
end

function cost_vol = compute_cost_volume(census1, census2, dmax)
    [H,W,~] = size(census1);
    cost_vol = zeros(H,W,dmax);
    
    for d = 1:dmax
        for i = 1:H
            for j = 1:W
                if j-d >= 1
                    desc1 = squeeze(census1(i,j,:));
                    desc2 = squeeze(census2(i,j-d,:));
                    cost_vol(i,j,d) = sum(xor(desc1, desc2));
                else
                    cost_vol(i,j,d) = 25; % 最大代价
                end
            end
        end
    end
end

function agg_cost = sgm_aggregation(cost_vol, guide)
    [H,W,D] = size(cost_vol);
    P1 = 10; P2 = 50;
    
    % 水平聚合
    cost_lr = cost_vol;
    for i = 1:H
        for j = 2:W
            for d = 1:D
                prev_min = min(cost_lr(i,j-1,max(1,d-1):min(D,d+1)));
                cost_lr(i,j,d) = cost_lr(i,j,d) + prev_min;
            end
        end
    end
    
    % 垂直聚合
    cost_tb = cost_vol;
    for j = 1:W
        for i = 2:H
            for d = 1:D
                prev_min = min(cost_tb(i-1,j,max(1,d-1):min(D,d+1)));
                cost_tb(i,j,d) = cost_tb(i,j,d) + prev_min;
            end
        end
    end
    
    agg_cost = cost_lr + cost_tb;
end

function disparity = winner_take_all(cost_vol)
    [H,W,~] = size(cost_vol);
    disparity = zeros(H,W);
    for i = 1:H
        for j = 1:W
            [~, idx] = min(squeeze(cost_vol(i,j,:)));
            disparity(i,j) = idx;
        end
    end
end

function [disp_lrc, invalid_mask] = lrc_check(dispL, dispR)
    [H,W] = size(dispL);
    disp_lrc = zeros(H,W);
    invalid_mask = false(H,W);
    
    for i = 1:H
        for j = 1:W
            d = dispL(i,j);
            if j-d >= 1 && abs(d - dispR(i,j-d)) <= 1
                disp_lrc(i,j) = d;
            else
                invalid_mask(i,j) = true;
            end
        end
    end
end

function disp_filled = median_filter(disp, mask)
    disp_filled = disp;
    [H,W] = size(disp);
    
    for i = 2:H-1
        for j = 2:W-1
            if mask(i,j)
                neighborhood = disp(i-1:i+1, j-1:j+1);
                disp_filled(i,j) = median(neighborhood(:));
            end
        end
    end
end
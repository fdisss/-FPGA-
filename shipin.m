clear;clc;

%===== 视频文件设置 ==========
videoFile = "C:\Users\35734\Desktop\新FPGA\abcd.mp4";  % 输入视频文件
outputVideoFile = 'disparity_video.avi';  % 输出视频文件

%===== 视频读写对象 ==========
videoReader = VideoReader(videoFile);
videoWriter = VideoWriter(outputVideoFile, 'Motion JPEG AVI');
videoWriter.FrameRate = videoReader.FrameRate;
open(videoWriter);

%===== 参数定义 ============
P1 = 100;
P2_ = 400;

fprintf('开始处理视频...\n');
frameCount = 0;

while hasFrame(videoReader)
    frameCount = frameCount + 1;
    fprintf('处理第 %d 帧\n', frameCount);
    
    %===== 读取立体图像对 ==========
    frame = readFrame(videoReader);
    
    % 假设视频是左右拼接的立体视频
    [H, W, ~] = size(frame);
    left_frame = frame(:, 1:W/2, :);
    right_frame = frame(:, W/2+1:end, :);
    
    % 转换为灰度图用于立体匹配
    L = rgb2gray(left_frame);
    R = rgb2gray(right_frame);
    
    %===== 生成代价立方体 ==========
    % 这里需要替换为实际的代价计算函数
    % 暂时使用简单的SAD代价作为示例
    D = 64;  % 视差范围
    cost_volume = computeCostVolume(L, R, D);
    [H,W,D] = size(cost_volume);
    
    %===== 变量声明 ============
    now_state_cost_vec = zeros(1,D);
    last_state_cost_vec = zeros(1,D);
    last_state_cost_vec_min=0;
    now_state_gray = 0;
    last_state_gray = 0;
    cost_volume_aggr_L_R = zeros([H,W,D]);
    cost_volume_aggr_T_B = zeros([H,W,D]);
    disp_aggr = zeros([H,W]);
    
    %====== 计算 从左到右聚合 ============
    for i=1:H
        %======= j=1时 ==========
        now_state_gray = L(i,1);
        last_state_gray=now_state_gray;
        now_state_cost_vec = squeeze(cost_volume(i,1,:))';
        last_state_cost_vec=now_state_cost_vec;
        last_state_cost_vec_min = min(last_state_cost_vec);
        for j=2:W
            now_state_gray = L(i,j);
            now_state_cost_vec = squeeze(cost_volume(i,j,:))';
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
            last_state_cost_vec = squeeze(cost_volume_aggr_L_R(i,j,:))';
            last_state_gray = now_state_gray;
            last_state_cost_vec_min = min_tmp;
        end
    end
    
    %====== 计算 从上到下聚合 ============
    for j=1:W
        %======= i=1时 ==========
        now_state_gray = L(1,j);
        last_state_gray=now_state_gray;
        now_state_cost_vec = squeeze(cost_volume(1,j,:))';
        last_state_cost_vec=now_state_cost_vec;
        last_state_cost_vec_min = min(last_state_cost_vec);
        for i=2:H
            now_state_gray = L(i,j);
            now_state_cost_vec = squeeze(cost_volume(i,j,:))';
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
            last_state_cost_vec = squeeze(cost_volume_aggr_T_B(i,j,:))';
            last_state_gray = now_state_gray;
            last_state_cost_vec_min = min_tmp;
        end
    end
    
    %=========== 视差计算 WTA ================
    for i=1:H
        for j=1:W
            combined_cost = squeeze(cost_volume_aggr_T_B(i,j,2:D-1)) + ...
                           squeeze(cost_volume_aggr_L_R(i,j,2:D-1));
            [~,min_index]=min(combined_cost);
            disp_aggr(i,j) = min_index; 
        end
    end
    
    %===== 生成彩色视差图 ==========
    % 方法1: 伪彩色映射
    disp_normalized = mat2gray(disp_aggr);  % 归一化到[0,1]
    color_disparity = disparityToColor(disp_normalized);
    
    % 方法2: 使用jet色彩映射
    % color_disparity = ind2rgb(gray2ind(mat2gray(disp_aggr), 256), jet(256));
    
    %===== 写入视频帧 ==========
    writeVideo(videoWriter, color_disparity);
    
end

%===== 清理资源 ==========
close(videoWriter);
fprintf('视频处理完成！输出文件: %s\n', outputVideoFile);
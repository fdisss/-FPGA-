
%======== 优化的SGM 1D聚合函数 ==========
function aggregated = fast_sgm_1d(costs, intensities, P1, P2_)
    [len, num_disp] = size(costs);
    aggregated = zeros(len, num_disp, 'single');
    
    % 第一像素直接复制
    aggregated(1, :) = costs(1, :);
    
    for pos = 2:len
        prev_cost = aggregated(pos-1, :);
        min_prev_cost = min(prev_cost);
        intensity_diff = abs(intensities(pos) - intensities(pos-1));
        P2 = max(P1, P2_ / (intensity_diff + 1e-6));
        
        for d = 1:num_disp
            % 计算四个路径代价
            cost_same = prev_cost(d);
            
            if d > 1
                cost_left = prev_cost(d-1) + P1;
            else
                cost_left = inf;
            end
            
            if d < num_disp
                cost_right = prev_cost(d+1) + P1;
            else
                cost_right = inf;
            end
            
            cost_other = min_prev_cost + P2;
            
            % 聚合代价
            min_cost = min([cost_same, cost_left, cost_right, cost_other]);
            aggregated(pos, d) = costs(pos, d) + min_cost - min_prev_cost;
        end
    end
end
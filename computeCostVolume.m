function cost_volume = computeCostVolume(L, R, D)
    % 简单的SAD代价计算
    [H, W] = size(L);
    cost_volume = zeros(H, W, D);
    
    for d = 1:D
        for i = 1:H
            for j = 1:W
                if j-d >= 1
                    cost_volume(i,j,d) = abs(double(L(i,j)) - double(R(i,j-d)));
                else
                    cost_volume(i,j,d) = 255;  % 最大代价
                end
            end
        end
    end
end
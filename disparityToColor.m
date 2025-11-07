function color_map = disparityToColor(disparity)
    % 将视差图转换为彩色图像
    % 使用HSV到RGB的转换创建彩虹色效果
    
    [H, W] = size(disparity);
    color_map = zeros(H, W, 3);
    
    for i = 1:H
        for j = 1:W
            % HSV色彩空间: H根据视差值变化，S和V固定
            h = 0.7 * (1 - disparity(i,j));  % 0.7对应蓝色到红色
            s = 0.8;  % 饱和度
            v = 0.9;  % 亮度
            
            % HSV转RGB
            if s == 0
                r = v; g = v; b = v;
            else
                h = h * 6;
                if h == 6
                    h = 0;
                end
                
                i_val = floor(h);
                f = h - i_val;
                
                p = v * (1 - s);
                q = v * (1 - s * f);
                t = v * (1 - s * (1 - f));
                
                switch i_val
                    case 0
                        r = v; g = t; b = p;
                    case 1
                        r = q; g = v; b = p;
                    case 2
                        r = p; g = v; b = t;
                    case 3
                        r = p; g = q; b = v;
                    case 4
                        r = t; g = p; b = v;
                    case 5
                        r = v; g = p; b = q;
                end
            end
            
            color_map(i,j,1) = r;
            color_map(i,j,2) = g;
            color_map(i,j,3) = b;
        end
    end
end
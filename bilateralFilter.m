% 双边滤波函数
function filtered = bilateralFilter(img, sigma_spatial, sigma_range)
    [H, W] = size(img);
    filtered = zeros(size(img));
    radius = ceil(2*sigma_spatial);
    
    for i = 1:H
        i_min = max(1, i-radius);
        i_max = min(H, i+radius);
        for j = 1:W
            j_min = max(1, j-radius);
            j_max = min(W, j+radius);
            
            weights = 0;
            weighted_sum = 0;
            
            for ii = i_min:i_max
                for jj = j_min:j_max
                    spatial_dist = sqrt((ii-i)^2 + (jj-j)^2);
                    range_dist = abs(img(ii,jj) - img(i,j));
                    
                    spatial_weight = exp(-spatial_dist^2 / (2*sigma_spatial^2));
                    range_weight = exp(-range_dist^2 / (2*sigma_range^2));
                    
                    total_weight = spatial_weight * range_weight;
                    weighted_sum = weighted_sum + total_weight * img(ii,jj);
                    weights = weights + total_weight;
                end
            end
            
            filtered(i,j) = weighted_sum / weights;
        end
    end
end

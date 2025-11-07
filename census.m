%======== census函数定义 ==========
function census_code = census(win)
    [h, w] = size(win);
    center_pixel = win(ceil(h/2), ceil(w/2));
    census_code = zeros(h, w);
    
    for i = 1:h
        for j = 1:w
            if win(i, j) >= center_pixel
                census_code(i, j) = 1;
            else
                census_code(i, j) = 0;
            end
        end
    end
end
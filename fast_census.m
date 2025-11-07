%======== 优化的census函数 ==========
function code = fast_census(win)
    center = win(ceil(end/2), ceil(end/2));
    code = uint64(0);
    [h, w] = size(win);
    for i = 1:h
        for j = 1:w
            if win(i, j) >= center
                code = bitset(code, (i-1)*w + j);
            end
        end
    end
end
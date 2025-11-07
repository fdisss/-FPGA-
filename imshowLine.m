function  imshowLine( I ,a,b )
%IMSHOWLINE 此处显示有关此函数的摘要
%   此处显示详细说明
    [H,~] = size(I);
    bb = floor(b/2);
    out = I;
    for i=1:H
        if( mod(i,a)==0)
            out(i-bb:i+bb,:)=255;
        end
    end
    imshow(out)
end


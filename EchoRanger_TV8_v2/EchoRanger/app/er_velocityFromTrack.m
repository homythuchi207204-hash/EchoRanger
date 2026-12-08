function v = er_velocityFromTrack(t, d)
    %ER_VELOCITYFROMTRACK Vận tốc xuyên tâm từ chuỗi khoảng cách theo thời gian: hệ số góc đường thẳng khớp.
    %   Dương = lại gần (khoảng cách giảm). Cần tối thiểu 3 điểm hợp lệ; ngược lại trả NaN.
    %   Đây là phương án dự phòng; khi TV7 nộp module Doppler thì cắm vào cfg.hooks.velocity.
    t = t(:);  d = d(:);
    ok = isfinite(d);
    if nnz(ok) < 3, v = NaN; return; end
    p = polyfit(t(ok), d(ok), 1);
    v = -p(1);
end



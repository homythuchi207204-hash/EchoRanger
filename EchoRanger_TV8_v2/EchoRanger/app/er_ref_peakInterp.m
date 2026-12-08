function [kRef, amp] = er_ref_peakInterp(env, k)
    %ER_REF_PEAKINTERP Nội suy parabol qua 3 điểm quanh đỉnh k -> chỉ số đỉnh có phần lẻ (đơn vị mẫu).
    kRef = k;  amp = env(k);
    if k <= 1 || k >= numel(env), return; end
    y1 = env(k-1);  y2 = env(k);  y3 = env(k+1);
    den = y1 - 2*y2 + y3;
    if den < 0
        delta = max(min(0.5 * (y1 - y3) / den, 0.5), -0.5);
        kRef = k + delta;
        amp = y2 - 0.25 * (y1 - y3) * delta;
    end
end



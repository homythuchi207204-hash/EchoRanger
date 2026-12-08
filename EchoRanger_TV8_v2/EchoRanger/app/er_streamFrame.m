function [x, dTrue] = er_streamFrame(cfg, scen, k)
    %ER_STREAMFRAME Khung thứ k của kịch bản streaming: vật chuyển động đều, dội lại ở hai đầu tầm đo.
    %   scen.d0 (m), scen.v (m/s, dương = lại gần), scen.snr (dB)
    %   Khung k ứng với thời điểm t = (k-1)*PRI. Vật tới biên [0.5, 4.5] m thì đổi chiều.
    lo = 0.5;  hi = 4.5;
    t = (k - 1) * cfg.PRI;
    p = scen.d0 - scen.v * t;
    span = hi - lo;
    u = mod(p - lo, 2 * span);
    if u > span, u = 2 * span - u; end
    dTrue = lo + u;
    x = er_makeFrame(cfg, dTrue, scen.snr);
end



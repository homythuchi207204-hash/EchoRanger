function y = er_ref_bandpass(x, cfg)
    %ER_REF_BANDPASS Lọc thông dải FIR (bản tham chiếu, cùng thiết kế TV3): bù trễ nhóm, độ dài ra = độ dài vào.
    x = x(:);
    b = fir1(cfg.bpOrder, cfg.bpBand / (cfg.fs/2), 'bandpass', hamming(cfg.bpOrder + 1));
    d = cfg.bpOrder / 2;
    y = filter(b, 1, [x; zeros(d, 1)]);
    y = y(d+1:end);
end



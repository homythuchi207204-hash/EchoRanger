function ref = er_ref_chirp(cfg)
    %ER_REF_CHIRP Chirp tham chiếu (bản tham chiếu của TV8, trùng tham số TV1): tuyến tính, cửa sổ Hann.
    N = round(cfg.T * cfg.fs);
    t = (0:N-1).' / cfg.fs;
    ref = chirp(t, cfg.f0, cfg.T, cfg.f1) .* hann(N, 'periodic');
end



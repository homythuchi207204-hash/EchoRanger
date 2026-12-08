function thr = er_ref_cfar(env, cfg)
    %ER_REF_CFAR Ngưỡng thích nghi SO-CFAR (lấy bên có nhiễu nền thấp hơn trong hai bên).
    %   Chọn SO thay vì CA vì CA bị "che" khi hai mục tiêu gần nhau (mục tiêu kia nằm trong ô huấn luyện
    %   làm ngưỡng vọt lên và mất cả hai đỉnh). thr = cfarAlpha * nhiễu nền; đỉnh hợp lệ khi env > thr.
    env = env(:);  N = numel(env);
    G = cfg.cfarGuard;  Tn = cfg.cfarTrain;
    e = [median(env) * ones(G+Tn, 1); env; median(env) * ones(G+Tn, 1)];   % đệm hai đầu
    kl = [ones(Tn, 1); zeros(G+1+G+Tn, 1)] / Tn;       % trung bình Tn ô bên trái (cách tâm G+1..G+Tn)
    kr = flipud(kl);                                   % trung bình Tn ô bên phải
    nl = conv(e, kl, 'same');
    nr = conv(e, kr, 'same');
    if isfield(cfg, 'cfarMode') && strcmpi(cfg.cfarMode, 'CA')
        noise = (nl + nr) / 2;
    else
        noise = min(nl, nr);
    end
    thr = cfg.cfarAlpha * noise(G+Tn+1 : G+Tn+N);
end



function [x, truth] = er_makeFrame(cfg, distances, snr_dB, amps)
    %ER_MAKEFRAME Một khung thu mô phỏng dài PRI: xung rò (biên độ 1) + các echo + nhiễu trắng.
    %   x = er_makeFrame(cfg, distances, snr_dB, amps)
    %   distances : khoảng cách các mục tiêu (m), có thể rỗng; độ trễ lẻ (không làm tròn tới mẫu)
    %   snr_dB    : SNR của echo đầu tiên so với nhiễu (mặc định Inf = không nhiễu)
    %   amps      : biên độ từng echo (mặc định 0.2)
    if nargin < 3 || isempty(snr_dB), snr_dB = Inf; end
    if nargin < 4 || isempty(amps), amps = 0.2 * ones(size(distances)); end
    L = round(cfg.PRI * cfg.fs);
    t = (0:L-1).' / cfg.fs;
    x = zeros(L, 1);
    x = addChirp(x, t, 0, 1.0, cfg);                       % xung rò trực tiếp loa -> micro
    for k = 1:numel(distances)
        x = addChirp(x, t, 2 * distances(k) / cfg.c, amps(k), cfg);
    end
    if isfinite(snr_dB)
        a0 = 0.2;  if ~isempty(amps), a0 = amps(1); end
        sigma = sqrt(a0^2 * mean(er_ref_chirp(cfg).^2) / 10^(snr_dB/10));
        x = x + sigma * randn(L, 1);
    end
    truth = distances(:);
end

function x = addChirp(x, t, tau, a, cfg)
    s = t - tau;
    m = s >= 0 & s < cfg.T;
    x(m) = x(m) + a * chirp(s(m), cfg.f0, cfg.T, cfg.f1) .* (0.5 - 0.5 * cos(2*pi*s(m) / cfg.T));
end



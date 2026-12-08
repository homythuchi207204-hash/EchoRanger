function T = er_errorTable(cfg, outFile, nTrials)
    %ER_ERRORTABLE Bảng theo dõi sai số: quét khoảng cách x SNR, mỗi ô nTrials lần nhiễu ngẫu nhiên.
    %   T = er_errorTable                      % mặc định cfg = er_config, 30 lần
    %   T = er_errorTable(cfg, 'docs/bang_theo_doi_sai_so.csv', 30)
    %   Cột: d_true_m, snr_dB, hit_rate (tỉ lệ tìm đúng mục tiêu, lệch < 10 cm), mean_mm, std_mm,
    %        maxabs_mm, extra_peaks (số đỉnh thừa trung bình mỗi khung), pass (hit 100% và maxabs <= dung sai)
    if nargin < 1 || isempty(cfg), cfg = er_config; end
    if nargin < 2, outFile = ""; end
    if nargin < 3 || isempty(nTrials), nTrials = 30; end

    s = rng;  restoreRng = onCleanup(@() rng(s));  rng(1);   % lặp lại được, không đổi trạng thái rng của bạn

    dists = [0.2 0.3 0.5 1 1.5 2 3 4 5];
    snrs  = [0 10 20];
    rows = zeros(numel(dists) * numel(snrs), 7);
    r = 0;
    for d = dists
        for snr = snrs
            err = nan(nTrials, 1);  extra = zeros(nTrials, 1);
            for k = 1:nTrials
                out = er_pipeline(er_makeFrame(cfg, d, snr), cfg);
                if ~isempty(out.distance)
                    [~, j] = min(abs(out.distance - d));
                    if abs(out.distance(j) - d) < 0.1
                        err(k) = out.distance(j) - d;
                    end
                    extra(k) = numel(out.distance) - 1;
                end
            end
            r = r + 1;
            hit = mean(isfinite(err));
            e = err(isfinite(err)) * 1e3;
            if isempty(e), e = NaN; end
            maxabs = max(abs(e));
            rows(r, :) = [d, snr, hit, mean(e), std(e), maxabs, mean(extra)];
        end
    end
    T = array2table(rows, 'VariableNames', ...
            {'d_true_m', 'snr_dB', 'hit_rate', 'mean_mm', 'std_mm', 'maxabs_mm', 'extra_peaks'});
    T.pass = T.hit_rate == 1 & T.maxabs_mm <= cfg.tolDistance * 1e3;
    if strlength(outFile) > 0
        folder = fileparts(outFile);
        if ~isempty(folder) && ~isfolder(folder), mkdir(folder); end
        writetable(T, outFile);
    end
end



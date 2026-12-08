function out = er_pipeline(x, cfg)
    %ER_PIPELINE Chuỗi xử lý hoàn chỉnh: lọc -> nén xung -> đường bao -> CFAR -> nội suy -> khoảng cách.
    %   out = er_pipeline(x, cfg)   % x: tín hiệu thu (một khung hoặc cả file), cfg: er_config
    %   Mỗi khâu dùng hàm của thành viên nếu có trong cfg.hooks, nếu không dùng bản tham chiếu er_ref_*.
    %
    %   out.filtered / compressed / envelope / threshold : vector cùng độ dài x
    %   out.peakIdx        chỉ số (từ 1) các đỉnh tìm thấy, tăng dần
    %   out.delaySamples   độ trễ sau nội suy (mẫu, đã trừ cfg.sysDelay)
    %   out.distance       khoảng cách (m) = c * độ trễ / 2
    %   out.amplitude      biên độ đường bao tại đỉnh
    %   out.used           khâu nào đang dùng hàm thành viên hay bản tham chiếu
    if nargin < 2, cfg = er_config; end
    x = x(:);  fs = cfg.fs;  h = cfg.hooks;
    used = struct('chirp', 'tham chiếu', 'bandpass', 'tham chiếu', 'matchedFilter', 'tham chiếu', ...
            'envelope', 'tham chiếu', 'detectPeaks', 'tham chiếu');
    if hasHook(h, 'chirp'),         ref = h.chirp(cfg);             used.chirp = 'thành viên';
    else,                           ref = er_ref_chirp(cfg); end
    ref = ref(:);

    % 1. Lọc thông dải
    if hasHook(h, 'bandpass'),      y = h.bandpass(x);              used.bandpass = 'thành viên';
    else,                           y = er_ref_bandpass(x, cfg); end
    y = y(:);

    % 2. Bộ lọc phối hợp (nén xung)
    if hasHook(h, 'matchedFilter'), r = h.matchedFilter(y, ref);    used.matchedFilter = 'thành viên';
    else,                           r = er_ref_matchedFilter(y, ref); end
    r = r(:);

    % 3. Đường bao Hilbert
    if hasHook(h, 'envelope'),      env = h.envelope(r);            used.envelope = 'thành viên';
    else,                           env = er_ref_envelope(r); end
    env = env(:);
    L = numel(env);

    % 4. Phát hiện đỉnh
    lag = (0:L-1).';
    minLag = round(2 * cfg.minRange / cfg.c * fs);
    maxLag = round(2 * cfg.maxRange / cfg.c * fs);
    if hasHook(h, 'detectPeaks')
        idx = h.detectPeaks(env);  idx = idx(:);
        thr = nan(L, 1);                                  used.detectPeaks = 'thành viên';
        idx = idx(lag(idx) >= minLag & lag(idx) <= maxLag);
    else
        thr = er_ref_cfar(env, cfg);
        isPk = false(L, 1);
        isPk(2:L-1) = env(2:L-1) > env(1:L-2) & env(2:L-1) >= env(3:L);
        idx = find(isPk & env > thr & lag >= minLag & lag <= maxLag);
    end

    % gộp đỉnh quá gần: giữ đỉnh mạnh nhất
    [~, ord] = sort(env(idx), 'descend');
    idx = idx(ord);
    sep = round(2 * cfg.minSep / cfg.c * fs);
    keep = zeros(0, 1);
    for i = 1:numel(idx)
        if all(abs(idx(i) - keep) > sep)
            keep(end+1, 1) = idx(i); %#ok<AGROW>
        end
    end
    keep = sort(keep);

    % 5. Nội suy parabol và đổi sang khoảng cách
    n = numel(keep);
    delaySamples = zeros(n, 1);  amp = zeros(n, 1);
    for i = 1:n
        [kRef, a] = er_ref_peakInterp(env, keep(i));
        delaySamples(i) = (kRef - 1) - cfg.sysDelay;
        amp(i) = a;
    end

    out.time = lag / fs;
    out.filtered = y;  out.compressed = r;  out.envelope = env;  out.threshold = thr;
    out.peakIdx = keep;
    out.delaySamples = delaySamples;
    out.distance = cfg.c * (delaySamples / fs) / 2;
    out.amplitude = amp;
    out.used = used;
    out.cfg = cfg;
end

function tf = hasHook(h, name)
    tf = isfield(h, name) && isa(h.(name), 'function_handle');
end



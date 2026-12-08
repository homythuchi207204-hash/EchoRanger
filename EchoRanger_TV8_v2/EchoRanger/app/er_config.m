function cfg = er_config(varargin)
    %ER_CONFIG Tham số chung của EchoRanger (một nguồn duy nhất cho pipeline, dashboard và test).
    %   cfg = er_config                  % giá trị mặc định
    %   cfg = er_config('c', 340)        % ghi đè từng tham số theo cặp tên-giá trị
    %
    %   cfg.hooks: cắm hàm của thành viên vào pipeline (để trống = dùng bản tham chiếu er_ref_*)
    %     cfg.hooks.chirp        = @(cfg)    ...   % trả vector chirp tham chiếu (TV1)
    %     cfg.hooks.bandpass     = @(x)      ...   % trả tín hiệu đã lọc, cùng độ dài x (TV3)
    %     cfg.hooks.matchedFilter= @(x, ref) ...   % trả đầu ra nén xung, cùng độ dài x; đỉnh tại mẫu (độ trễ + 1) (TV4)
    %     cfg.hooks.envelope     = @(r)      ...   % trả đường bao (không âm) (TV5)
    %     cfg.hooks.detectPeaks  = @(env)    ...   % trả chỉ số (từ 1) của các đỉnh được phát hiện (TV5)
    %     cfg.hooks.velocity     = @(t, d)   ...   % trả vận tốc (m/s, dương = lại gần) từ chuỗi khoảng cách (TV7)
    %   Gom việc cắm hook vào một chỗ: app/er_teamHooks.m, rồi:  cfg = er_config('hooks', er_teamHooks);

    cfg.fs        = 48000;        % Hz
    cfg.c         = 343;          % m/s (khoảng 20 °C); đổi nhiệt độ: er_soundSpeed
    cfg.f0        = 5e3;          % Hz – đầu băng chirp
    cfg.f1        = 15e3;         % Hz – cuối băng chirp
    cfg.T         = 8e-3;         % s  – độ dài chirp
    cfg.bpBand    = [4e3 16e3];   % Hz – dải thông bộ lọc (theo TV3)
    cfg.bpOrder   = 200;          % bậc FIR, cửa sổ Hamming (theo TV3)
    cfg.PRI       = 40e-3;        % s  – chu kỳ lặp xung (theo TV7)
    cfg.M         = 16;           % số xung trong một chuỗi (theo TV7)
    cfg.minRange  = 0.2;          % m  – bỏ qua đỉnh gần hơn (đỉnh rò loa–micro ở độ trễ 0)
    cfg.maxRange  = 5.5;          % m
    cfg.cfarGuard = 8;            % ô bảo vệ mỗi bên
    cfg.cfarTrain = 32;           % ô huấn luyện mỗi bên
    cfg.cfarAlpha = 10; % hệ số ngưỡng (nhân với nhiễu nền ước lượng)
    cfg.cfarMode = 'SO'; % 'SO' (mặc định, chịu được 2 mục tiêu gần nhau) hoặc 'CA' (trung bình hai bên, như mô tả Tuần 1 của TV5)
    cfg.minSep    = 0.04;         % m  – hai đỉnh gần hơn mức này bị gộp thành một
    cfg.sysDelay  = 0;            % mẫu – độ trễ hệ thống từ hiệu chuẩn (TV1, TV2)
    cfg.tolDistance = 0.02;       % m  – sai số cho phép của test
    cfg.hooks     = struct();

    if mod(numel(varargin), 2) ~= 0
        error('EchoRanger:BadArgs', 'er_config nhận các cặp tên-giá trị.');
    end
    for k = 1:2:numel(varargin)
        cfg.(varargin{k}) = varargin{k+1};
    end
end



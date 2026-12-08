function hooks = er_teamHooks()
    %ER_TEAMHOOKS Nơi duy nhất nối module thật của thành viên vào pipeline/dashboard/test.
    %   Mặc định để trống (dùng bản tham chiếu er_ref_*). Khi module của bạn đã nằm trong src/ và chữ ký
    %   hàm đã được cả nhóm chốt, bỏ dấu % ở dòng tương ứng rồi chạy lại:
    %       >> run_all_tests                      % TestTeamModules sẽ kiểm tra module thật
    %       >> app = EchoRangerDashboard; app.setConfig(er_config('hooks', er_teamHooks));
    %
    %   LƯU Ý: các dòng dưới là GỢI Ý theo tên file trong báo cáo Tuần 1; hãy sửa đúng tham số/đầu ra
    %   của hàm thật (ví dụ vector hàng/cột, có bù trễ hay không) trước khi bật.
    hooks = struct();
    % hooks.chirp         = @(cfg)      taoChirp(...);                       % TV1: trả vector chirp
    % hooks.bandpass      = @(x)        bandpass_apply(x);                   % TV3: lọc FIR 4–16 kHz
    % hooks.matchedFilter = @(x, ref)   matched_filter_fft(x, ref);          % TV4: đỉnh tại mẫu (trễ + 1)
    % hooks.envelope      = @(r)        compute_hilbert_envelope(r);         % TV5
    % hooks.detectPeaks   = @(env)      detect_peaks_cfar(env);              % TV5: trả chỉ số đỉnh
    % hooks.velocity      = @(t, d)     ...;                                 % TV7: từ chuỗi khoảng cách
end



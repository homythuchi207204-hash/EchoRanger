classdef EchoRangerDashboard < matlab.apps.AppBase
    %ECHORANGERDASHBOARD Dashboard EchoRanger (TV8) – v1 (Tuần 2) + v2 (Tuần 3).
    %
    %   Bố cục:
    %     [Trái]  1. Chọn & tải file WAV
    %             2. Thông tin tín hiệu (tên file, số mẫu, thời lượng, fs, số kênh)
    %             3. Kiểm tra chất lượng tín hiệu + tóm tắt kết quả pipeline
    %     [Phải]  4. Đồ thị tín hiệu (tab Dạng sóng / Phổ) – zoom, pan, khôi phục
    %             5. Kết quả xử lý:
    %                  Lọc thông dải      (v1) tín hiệu thu và tín hiệu sau lọc
    %                  Nén xung           (v1) đường bao, ngưỡng CFAR, các đỉnh, khoảng cách
    %                  Khoảng cách / vận tốc – streaming (v2) mô phỏng vật chuyển động, đo thời gian thực
    %
    %   Pipeline lấy từ er_pipeline; cắm hàm của thành viên qua cfg.hooks (xem er_config):
    %       app = EchoRangerDashboard;
    %       cfg = er_config;  cfg.hooks.bandpass = @(x) bandpass_apply(x);
    %       app.setConfig(cfg);
    %
    %   Chạy:  app = EchoRangerDashboard;

    properties (Access = public)
        UIFigure      matlab.ui.Figure
        % Khu 1: tải file
        LoadButton    matlab.ui.control.Button
        SampleButton  matlab.ui.control.Button
        PathField     matlab.ui.control.EditField
        % Khu 2: thông tin
        InfoTable     matlab.ui.control.Table
        % Khu 3: chất lượng
        QualityArea   matlab.ui.control.TextArea
        % Khu 4: đồ thị tín hiệu
        PlotTabs      matlab.ui.container.TabGroup
        AxWave        matlab.ui.control.UIAxes
        AxSpec        matlab.ui.control.UIAxes
        ResetButton   matlab.ui.control.Button
        % Khu 5: kết quả xử lý
        ResultTabs    matlab.ui.container.TabGroup
        AxFiltered    matlab.ui.control.UIAxes   % v1: đầu ra lọc (TV3)
        AxCompressed  matlab.ui.control.UIAxes   % v1: đầu ra nén xung + CFAR (TV4, TV5)
        AxResult      matlab.ui.control.UIAxes   % v2: khoảng cách theo thời gian (TV6)
        AxVelocity    matlab.ui.control.UIAxes   % v2: vận tốc theo thời gian (TV7)
        % điều khiển streaming (v2)
        D0Field       matlab.ui.control.NumericEditField
        VField        matlab.ui.control.NumericEditField
        SnrField      matlab.ui.control.NumericEditField
        StartButton   matlab.ui.control.Button
        StopButton    matlab.ui.control.Button
        DistLabel     matlab.ui.control.Label
        VelLabel      matlab.ui.control.Label
        StatusLabel   matlab.ui.control.Label
    end

    properties (SetAccess = private)
        Signal (:,1) double = zeros(0, 1)
        Fs       (1,1) double = NaN
        FileInfo struct = struct()
        Quality  struct = struct()
        Cfg      struct = er_config
        Result   struct = struct()
        Stream   struct = struct('k', 0, 't', [], 'd', [], 'dTrue', [], 'v', [], 'scen', struct())
    end

    properties (Access = private)
        StreamTimer = []
        LineDist    = []
        LineTrue    = []
        LineVel     = []
    end

    methods (Access = public)
        function app = EchoRangerDashboard
            createComponents(app);
            registerApp(app, app.UIFigure);
            app.UIFigure.Visible = 'on';
            if nargout == 0, clear app; end
        end

        function delete(app)
            stopStream(app);
            if ~isempty(app.UIFigure) && isvalid(app.UIFigure)
                delete(app.UIFigure);
            end
        end

        function setConfig(app, cfg)
            %SETCONFIG Đổi cấu hình/hook của pipeline (xem er_config); chạy lại nếu đã nạp tín hiệu.
            app.Cfg = cfg;
            runPipeline(app);
        end

        function loadFile(app, filename)
            %LOADFILE Đọc + kiểm tra WAV, cập nhật toàn bộ hiển thị (gọi được từ test/script).
            [x, fs, info] = er_loadWav(filename);   % ném lỗi có mã nếu file không hợp lệ
            app.Signal = x;  app.Fs = fs;  app.FileInfo = info;
            app.Quality = er_checkSignal(x, fs);
            refreshDisplay(app);
            runPipeline(app);
        end

        function runPipeline(app)
            %RUNPIPELINE Chạy lọc -> nén xung -> CFAR -> khoảng cách trên tín hiệu đã nạp, cập nhật tab v1.
            if isempty(app.Signal), return; end
            if app.Fs ~= app.Cfg.fs
                app.QualityArea.Value = [qualityLines(app); ...
                        {sprintf('CẢNH BÁO: fs file = %d Hz khác cấu hình %d Hz – bỏ qua xử lý.', app.Fs, app.Cfg.fs)}];
                return;
            end
            app.Result = er_pipeline(app.Signal, app.Cfg);
            showPipelineResult(app);
        end

        function startStream(app)
            %STARTSTREAM Bắt đầu mô phỏng streaming: mỗi khung dài PRI = 40 ms, xử lý rồi cập nhật đồ thị.
            stopStream(app);
            scen = struct('d0', app.D0Field.Value, 'v', app.VField.Value, 'snr', app.SnrField.Value);
            app.Stream = struct('k', 0, 't', [], 'd', [], 'dTrue', [], 'v', [], 'scen', scen);
            prepareStreamAxes(app);
            app.StartButton.Enable = 'off';
            app.StopButton.Enable = 'on';
            app.StatusLabel.Text = 'Đang chạy: mỗi khung = 40 ms mô phỏng.';
            app.StreamTimer = timer('ExecutionMode', 'fixedSpacing', 'Period', 0.05, 'BusyMode', 'drop', ...
                    'TimerFcn', @(~,~) onTick(app), 'ErrorFcn', @(~,~) stopStream(app));
            start(app.StreamTimer);
        end

        function stopStream(app)
            %STOPSTREAM Dừng và xóa bộ đếm thời gian (an toàn khi gọi nhiều lần).
            if ~isempty(app.StreamTimer) && isvalid(app.StreamTimer)
                stop(app.StreamTimer);
                delete(app.StreamTimer);
            end
            app.StreamTimer = [];
            if ~isempty(app.UIFigure) && isvalid(app.UIFigure) && ~isempty(app.StartButton) && isvalid(app.StartButton)
                app.StartButton.Enable = 'on';
                app.StopButton.Enable = 'off';
                if app.Stream.k > 0
                    app.StatusLabel.Text = sprintf('Đã dừng sau %d khung.', app.Stream.k);
                end
            end
        end

        function stepStream(app)
            %STEPSTREAM Xử lý đúng một khung của kịch bản (timer gọi hàm này; test cũng gọi được).
            S = app.Stream;
            if isempty(fieldnames(S.scen))
                S.scen = struct('d0', app.D0Field.Value, 'v', app.VField.Value, 'snr', app.SnrField.Value);
            end
            k = S.k + 1;
            [x, dTrue] = er_streamFrame(app.Cfg, S.scen, k);
            out = er_pipeline(x, app.Cfg);
            t = (k - 1) * app.Cfg.PRI;
            if isempty(out.distance)
                d = NaN;
            else
                [~, j] = max(out.amplitude);          % mục tiêu mạnh nhất
                d = out.distance(j);
            end
            S.k = k;
            S.t(end+1, 1) = t;  S.d(end+1, 1) = d;  S.dTrue(end+1, 1) = dTrue;
            i0 = max(1, numel(S.t) - 9);              % cửa sổ 10 khung gần nhất
            if isfield(app.Cfg.hooks, 'velocity') && isa(app.Cfg.hooks.velocity, 'function_handle')
                v = app.Cfg.hooks.velocity(S.t(i0:end), S.d(i0:end));
            else
                v = er_velocityFromTrack(S.t(i0:end), S.d(i0:end));
            end
            S.v(end+1, 1) = v;
            keepN = 200;                              % giữ 200 khung (8 s) gần nhất
            if numel(S.t) > keepN
                S.t = S.t(end-keepN+1:end);  S.d = S.d(end-keepN+1:end);
                S.dTrue = S.dTrue(end-keepN+1:end);  S.v = S.v(end-keepN+1:end);
            end
            app.Stream = S;
            updateStreamDisplay(app, d, v);
        end
    end

    methods (Access = private)
        function createComponents(app)
            app.UIFigure = uifigure('Visible', 'off', ...
                    'Position', [60 40 1300 820], 'Name', 'EchoRanger – Dashboard v2', ...
                    'CloseRequestFcn', @(~,~) delete(app));

            root = uigridlayout(app.UIFigure, [1 2]);
            root.ColumnWidth = {300, '1x'};

            % ================= Cột trái =================
            left = uigridlayout(root, [3 1]);
            left.RowHeight = {135, 190, '1x'};
            left.Padding = [0 0 0 0];

            % --- Khu 1: tải file ---
            p1 = uipanel(left, 'Title', '1. Chọn và tải file WAV');
            g1 = uigridlayout(p1, [3 1]);
            g1.RowHeight = {26, 26, 26};
            g1.Padding = [8 8 8 8];
            g1.RowSpacing = 4;
            app.LoadButton = uibutton(g1, 'Text', 'Mở file WAV...', ...
                    'ButtonPushedFcn', @(~,~) onLoad(app));
            app.SampleButton = uibutton(g1, 'Text', 'Tạo và nạp tín hiệu mẫu', ...
                    'ButtonPushedFcn', @(~,~) onSample(app));
            app.PathField = uieditfield(g1, 'text', 'Editable', 'off', ...
                    'Value', '(chưa nạp file)');

            % --- Khu 2: thông tin tín hiệu ---
            p2 = uipanel(left, 'Title', '2. Thông tin tín hiệu');
            g2 = uigridlayout(p2, [1 1]);
            app.InfoTable = uitable(g2, 'ColumnName', {'Thông số', 'Giá trị'}, ...
                    'RowName', {}, 'ColumnWidth', {110, 'auto'}, ...
                    'Data', infoRows(app, false));

            % --- Khu 3: chất lượng ---
            p3 = uipanel(left, 'Title', '3. Kiểm tra chất lượng tín hiệu');
            g3 = uigridlayout(p3, [1 1]);
            app.QualityArea = uitextarea(g3, 'Editable', 'off', ...
                    'Value', {'Chưa có dữ liệu.'});

            % ================= Cột phải =================
            right = uigridlayout(root, [2 1]);
            right.RowHeight = {'1x', '1.15x'};
            right.Padding = [0 0 0 0];

            % --- Khu 4: đồ thị tín hiệu ---
            p4 = uipanel(right, 'Title', '4. Đồ thị tín hiệu (kéo chuột để pan; dùng thanh công cụ góc phải đồ thị để zoom)');
            g4 = uigridlayout(p4, [2 1]);
            g4.RowHeight = {'1x', 28};
            app.PlotTabs = uitabgroup(g4);
            tw = uitab(app.PlotTabs, 'Title', 'Dạng sóng');
            gw = uigridlayout(tw, [1 1]);
            app.AxWave = uiaxes(gw);
            styleAxes(app, app.AxWave, 'Dạng sóng theo thời gian', 'Thời gian (ms)', 'Biên độ');
            ts = uitab(app.PlotTabs, 'Title', 'Phổ biên độ');
            gs = uigridlayout(ts, [1 1]);
            app.AxSpec = uiaxes(gs);
            styleAxes(app, app.AxSpec, 'Phổ biên độ', 'Tần số (kHz)', '|X(f)| (dB)');
            app.ResetButton = uibutton(g4, 'Text', 'Xem toàn bộ tín hiệu', ...
                    'ButtonPushedFcn', @(~,~) onResetView(app), 'Enable', 'off');

            % --- Khu 5: kết quả xử lý ---
            p5 = uipanel(right, 'Title', '5. Kết quả xử lý');
            g5 = uigridlayout(p5, [1 1]);
            app.ResultTabs = uitabgroup(g5);
            t1 = uitab(app.ResultTabs, 'Title', 'Lọc thông dải (v1)');
            app.AxFiltered = uiaxes(uigridlayout(t1, [1 1]));
            styleAxes(app, app.AxFiltered, 'Đầu ra lọc thông dải – nạp tín hiệu để xem', 'Thời gian (ms)', 'Biên độ');
            t2 = uitab(app.ResultTabs, 'Title', 'Nén xung + CFAR (v1)');
            app.AxCompressed = uiaxes(uigridlayout(t2, [1 1]));
            styleAxes(app, app.AxCompressed, 'Đường bao sau nén xung – nạp tín hiệu để xem', 'Thời gian (ms)', 'Biên độ');

            % --- Tab streaming (v2): điều khiển bên trái, đồ thị bên phải ---
            t3 = uitab(app.ResultTabs, 'Title', 'Khoảng cách / vận tốc – streaming (v2)');
            g3 = uigridlayout(t3, [1 2]);
            g3.ColumnWidth = {250, '1x'};
            ctl = uigridlayout(g3, [10 2]);
            ctl.RowHeight = {22, 26, 26, 26, 30, 30, 36, 36, 40, '1x'};
            ctl.ColumnWidth = {125, '1x'};
            lbl = uilabel(ctl, 'Text', 'Kịch bản mô phỏng', 'FontWeight', 'bold');
            lbl.Layout.Column = [1 2];
            uilabel(ctl, 'Text', 'Khoảng cách đầu (m)');
            app.D0Field = uieditfield(ctl, 'numeric', 'Value', 3, 'Limits', [0.5 4.5]);
            uilabel(ctl, 'Text', 'Vận tốc (m/s)', 'Tooltip', 'Dương = vật lại gần, âm = vật ra xa');
            app.VField = uieditfield(ctl, 'numeric', 'Value', 0.5, 'Limits', [-3 3]);
            uilabel(ctl, 'Text', 'SNR (dB)');
            app.SnrField = uieditfield(ctl, 'numeric', 'Value', 20, 'Limits', [-10 60]);
            app.StartButton = uibutton(ctl, 'Text', 'Bắt đầu streaming', ...
                    'ButtonPushedFcn', @(~,~) startStream(app));
            app.StartButton.Layout.Column = [1 2];
            app.StopButton = uibutton(ctl, 'Text', 'Dừng', 'Enable', 'off', ...
                    'ButtonPushedFcn', @(~,~) stopStream(app));
            app.StopButton.Layout.Column = [1 2];
            uilabel(ctl, 'Text', 'Khoảng cách');
            app.DistLabel = uilabel(ctl, 'Text', '-', 'FontSize', 20, 'FontWeight', 'bold');
            uilabel(ctl, 'Text', 'Vận tốc');
            app.VelLabel = uilabel(ctl, 'Text', '-', 'FontSize', 20, 'FontWeight', 'bold');
            app.StatusLabel = uilabel(ctl, 'Text', 'Chưa chạy.', 'WordWrap', 'on');
            app.StatusLabel.Layout.Column = [1 2];

            plots = uigridlayout(g3, [2 1]);
            plots.Padding = [0 0 0 0];
            app.AxResult = uiaxes(plots);
            styleAxes(app, app.AxResult, 'Khoảng cách theo thời gian', 'Thời gian (s)', 'Khoảng cách (m)');
            app.AxVelocity = uiaxes(plots);
            styleAxes(app, app.AxVelocity, 'Vận tốc xuyên tâm (dương = lại gần)', 'Thời gian (s)', 'Vận tốc (m/s)');
        end

        function styleAxes(~, ax, ttl, xl, yl)
            title(ax, ttl); xlabel(ax, xl); ylabel(ax, yl);
            grid(ax, 'on');
        end

        function rows = infoRows(app, loaded)
            if ~loaded
                rows = {'Tên file', '-'; 'Số mẫu', '-'; 'Thời lượng', '-'; ...
                        'Tần số lấy mẫu', '-'; 'Số kênh', '-'};
            else
                i = app.FileInfo;
                rows = {'Tên file',        char(i.Name); ...
                        'Số mẫu',          sprintf('%d', i.NumSamples); ...
                        'Thời lượng',      sprintf('%.3f ms (%.4f s)', i.Duration*1e3, i.Duration); ...
                        'Tần số lấy mẫu',  sprintf('%d Hz', i.SampleRate); ...
                        'Số kênh',         sprintf('%d (dùng kênh 1)', i.NumChannels)};
            end
        end

        function onLoad(app)
            [f, p] = uigetfile({'*.wav', 'File WAV (*.wav)'}, 'Chọn file WAV');
            figure(app.UIFigure);                 % lấy lại focus sau hộp thoại
            if isequal(f, 0), return; end
            tryLoad(app, fullfile(p, f));
        end

        function onSample(app)
            try
                tryLoad(app, generateSampleWav());
            catch ME
                uialert(app.UIFigure, ME.message, 'Không tạo được tín hiệu mẫu');
            end
        end

        function tryLoad(app, filename)
            try
                loadFile(app, filename);
            catch ME
                uialert(app.UIFigure, ME.message, 'File không hợp lệ');
            end
        end

        function onResetView(app)
            if isempty(app.Signal), return; end
            xlim(app.AxWave, [0 (numel(app.Signal)-1) / app.Fs * 1e3]);
            ylim(app.AxWave, 'auto');
            xlim(app.AxSpec, [0 app.Fs/2e3]);
            ylim(app.AxSpec, 'auto');
        end

        function enableZoomPan(~, ax)
            axtoolbar(ax, {'zoomin', 'zoomout', 'pan', 'restoreview'});
            enableDefaultInteractivity(ax);       % cuộn chuột = zoom, kéo = pan
        end

        function lines = qualityLines(app)
            %QUALITYLINES Các dòng kiểm tra chất lượng tín hiệu (dựng lại từ app.Quality, không cộng dồn).
            q = app.Quality;
            lines = [q.Messages; ...
                    {sprintf('Đỉnh = %.3f | RMS = %.4f', q.Peak, q.RMS)}; ...
                    {sprintf('Nhiễu nền ≈ %.5f | DC = %.5f', q.NoiseStd, q.DCOffset)}];
        end
        function refreshDisplay(app)
            x = app.Signal;  fs = app.Fs;  N = numel(x);
            t = (0:N-1).' / fs * 1e3;             % ms

            plot(app.AxWave, t, x);
            title(app.AxWave, sprintf('Dạng sóng – %s', app.FileInfo.Name), 'Interpreter', 'none');
            xlim(app.AxWave, [0 max(t(end), eps)]);
            enableZoomPan(app, app.AxWave);

            nfft = 2^nextpow2(N);
            X = fft(x .* hann(N, 'periodic'), nfft);
            f = (0:nfft/2).' * fs / nfft / 1e3;   % kHz
            plot(app.AxSpec, f, 20*log10(abs(X(1:nfft/2+1)) + eps));
            xlim(app.AxSpec, [0 fs/2e3]);
            enableZoomPan(app, app.AxSpec);

            app.PathField.Value = char(fullfile(app.FileInfo.Path, app.FileInfo.Name));
            app.InfoTable.Data = infoRows(app, true);

            app.QualityArea.Value = qualityLines(app);
            app.ResetButton.Enable = 'on';
        end

        function showPipelineResult(app)
            r = app.Result;
            t = r.time * 1e3;                               % ms

            ax = app.AxFiltered;
            cla(ax);  hold(ax, 'on');
            plot(ax, t, app.Signal, 'Color', [0.75 0.75 0.75]);
            plot(ax, t, r.filtered, 'Color', [0 0.447 0.741]);
            hold(ax, 'off');
            legend(ax, {'Tín hiệu thu', sprintf('Sau lọc %.0f–%.0f kHz', app.Cfg.bpBand(1)/1e3, app.Cfg.bpBand(2)/1e3)}, ...
                    'Location', 'northeast');
            title(ax, sprintf('Đầu ra lọc thông dải (%s)', r.used.bandpass));
            xlim(ax, [0 max(t(end), eps)]);
            enableZoomPan(app, ax);

            ax = app.AxCompressed;
            cla(ax);  hold(ax, 'on');
            plot(ax, t, r.envelope, 'Color', [0 0.447 0.741]);
            plot(ax, t, r.threshold, '--', 'Color', [0.85 0.325 0.098]);
            plot(ax, t(r.peakIdx), r.envelope(r.peakIdx), 'v', 'MarkerFaceColor', [0.85 0.325 0.098], ...
                    'MarkerEdgeColor', 'none', 'MarkerSize', 8);
            hold(ax, 'off');
            legend(ax, {'Đường bao sau nén xung', 'Ngưỡng CFAR', 'Đỉnh phát hiện'}, 'Location', 'northeast');
            title(ax, sprintf('Nén xung + CFAR – %s', EchoRangerDashboard.distanceText(r.distance)));
            xlim(ax, [0 max(t(end), eps)]);
            enableZoomPan(app, ax);

            app.QualityArea.Value = [qualityLines(app); ...
                    {sprintf('Pipeline: %s', EchoRangerDashboard.distanceText(r.distance))}; ...
                    {sprintf('Khâu dùng: chirp=%s | lọc=%s | phối hợp=%s | bao=%s | đỉnh=%s', r.used.chirp, ...
                    r.used.bandpass, r.used.matchedFilter, r.used.envelope, r.used.detectPeaks)}];
        end

        function prepareStreamAxes(app)
            ax = app.AxResult;
            cla(ax);  hold(ax, 'on');
            app.LineTrue = plot(ax, NaN, NaN, '--', 'Color', [0.6 0.6 0.6]);
            app.LineDist = plot(ax, NaN, NaN, '.-', 'Color', [0 0.447 0.741]);
            hold(ax, 'off');
            ylim(ax, [0 5.5]);
            legend(ax, {'Chuẩn (mô phỏng)', 'Ước lượng'}, 'Location', 'northeast');
            ax = app.AxVelocity;
            cla(ax);
            app.LineVel = plot(ax, NaN, NaN, '.-', 'Color', [0.85 0.325 0.098]);
            ylim(ax, [-3 3]);
        end

        function updateStreamDisplay(app, d, v)
            S = app.Stream;
            if ~isempty(app.LineDist) && isvalid(app.LineDist)
                set(app.LineTrue, 'XData', S.t, 'YData', S.dTrue);
                set(app.LineDist, 'XData', S.t, 'YData', S.d);
                set(app.LineVel,  'XData', S.t, 'YData', S.v);
                xl = [max(0, S.t(end) - 8), max(S.t(end), 8)];
                xlim(app.AxResult, xl);
                xlim(app.AxVelocity, xl);
            end
            if isnan(d), app.DistLabel.Text = 'không thấy';
            else,        app.DistLabel.Text = sprintf('%.3f m', d); end
            if isnan(v), app.VelLabel.Text = '-';
            else,        app.VelLabel.Text = sprintf('%+.2f m/s', v); end
            drawnow limitrate;
        end

        function onTick(app)
            if isempty(app.UIFigure) || ~isvalid(app.UIFigure), return; end
            try
                stepStream(app);
            catch ME
                stopStream(app);
                app.StatusLabel.Text = ['Lỗi: ' ME.message];
            end
        end
    end

    methods (Static, Access = private)
        function txt = distanceText(d)
            if isempty(d)
                txt = 'không phát hiện mục tiêu';
            else
                txt = sprintf('%d mục tiêu: %s', numel(d), strjoin(compose('%.3f m', d(:).'), ', '));
            end
        end
    end
end



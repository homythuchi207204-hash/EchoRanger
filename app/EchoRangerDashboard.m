classdef EchoRangerDashboard < matlab.apps.AppBase
%ECHORANGERDASHBOARD Dashboard EchoRanger – phiên bản khởi tạo (Tuần 1, TV8).
%
%   Bố cục:
%     [Trái]  1. Chọn & tải file WAV
%             2. Thông tin tín hiệu (tên file, số mẫu, thời lượng, fs, số kênh)
%             3. Kiểm tra chất lượng tín hiệu
%     [Phải]  4. Đồ thị tín hiệu (tab Dạng sóng / Phổ) – zoom, pan, khôi phục
%             5. Kết quả xử lý (tab Lọc / Nén xung / Khoảng cách–vận tốc: tích hợp Tuần 2–3)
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
        % Khu 5: kết quả xử lý (chỗ giữ sẵn)
        ResultTabs    matlab.ui.container.TabGroup
        AxFiltered    matlab.ui.control.UIAxes   % Tuần 2: đầu ra lọc (TV3)
        AxCompressed  matlab.ui.control.UIAxes   % Tuần 2: đầu ra nén xung (TV4)
        AxResult      matlab.ui.control.UIAxes   % Tuần 3: khoảng cách/vận tốc (TV6, TV7)
    end

    properties (SetAccess = private)
        Signal   (:,1) double = []
        Fs       (1,1) double = NaN
        FileInfo struct = struct()
        Quality  struct = struct()
    end

    methods (Access = public)
        function app = EchoRangerDashboard
            createComponents(app);
            registerApp(app, app.UIFigure);
            app.UIFigure.Visible = 'on';
            if nargout == 0, clear app; end
        end

        function delete(app)
            if ~isempty(app.UIFigure) && isvalid(app.UIFigure)
                delete(app.UIFigure);
            end
        end

        function loadFile(app, filename)
            %LOADFILE Đọc + kiểm tra WAV, cập nhật toàn bộ hiển thị (gọi được từ test/script).
            [x, fs, info] = er_loadWav(filename);   % ném lỗi có mã nếu file không hợp lệ
            app.Signal = x;  app.Fs = fs;  app.FileInfo = info;
            app.Quality = er_checkSignal(x, fs);
            refreshDisplay(app);
        end
    end

    methods (Access = private)
        function createComponents(app)
            app.UIFigure = uifigure('Visible', 'off', ...
                'Position', [80 60 1250 760], 'Name', 'EchoRanger – Dashboard');

            root = uigridlayout(app.UIFigure, [1 2]);
            root.ColumnWidth = {300, '1x'};

            % ================= Cột trái =================
            left = uigridlayout(root, [3 1]);
            left.RowHeight = {120, 190, '1x'};
            left.Padding = [0 0 0 0];

            % --- Khu 1: tải file ---
            p1 = uipanel(left, 'Title', '1. Chọn và tải file WAV');
            g1 = uigridlayout(p1, [3 1]);
            g1.RowHeight = {28, 28, 28};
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
            right.RowHeight = {'1.3x', '1x'};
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

            % --- Khu 5: kết quả xử lý (chỗ giữ sẵn) ---
            p5 = uipanel(right, 'Title', '5. Kết quả xử lý (tích hợp ở các tuần sau)');
            g5 = uigridlayout(p5, [1 1]);
            app.ResultTabs = uitabgroup(g5);
            t1 = uitab(app.ResultTabs, 'Title', 'Lọc thông dải (Tuần 2)');
            app.AxFiltered = uiaxes(uigridlayout(t1, [1 1]));
            styleAxes(app, app.AxFiltered, 'Đầu ra lọc – chờ TV3', 'Thời gian (ms)', 'Biên độ');
            t2 = uitab(app.ResultTabs, 'Title', 'Nén xung (Tuần 2)');
            app.AxCompressed = uiaxes(uigridlayout(t2, [1 1]));
            styleAxes(app, app.AxCompressed, 'Đầu ra bộ lọc phối hợp – chờ TV4', 'Thời gian (ms)', 'Biên độ');
            t3 = uitab(app.ResultTabs, 'Title', 'Khoảng cách / vận tốc (Tuần 3)');
            app.AxResult = uiaxes(uigridlayout(t3, [1 1]));
            styleAxes(app, app.AxResult, 'Kết quả đo – chờ TV6/TV7', 'Thời gian (s)', 'Khoảng cách (m)');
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

            q = app.Quality;
            app.QualityArea.Value = [q.Messages; ...
                {sprintf('Đỉnh = %.3f | RMS = %.4f', q.Peak, q.RMS)}; ...
                {sprintf('Nhiễu nền ≈ %.5f | DC = %.5f', q.NoiseStd, q.DCOffset)}];
            app.ResetButton.Enable = 'on';
        end
    end
end

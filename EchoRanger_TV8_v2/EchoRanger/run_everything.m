function out = run_everything(varargin)
    %RUN_EVERYTHING Chạy tất cả một lần: mọi unit test của mọi module + bảng sai số, rồi tổng hợp theo thành viên.
    %
    %   >> run_everything
    %   >> run_everything('Extra', {'D:\radar_work'})   % thêm thư mục chứa module/test của thành viên khác
    %   >> run_everything('ErrorTable', false)          % bỏ bước bảng theo dõi sai số
    %   >> run_everything('Dashboard', true)            % cuối cùng mở dashboard và nạp WAV mẫu
    %
    %   Tìm mọi file có tên bắt đầu hoặc kết thúc bằng "test" trong thư mục này (và các thư mục Extra):
    %     - file kiểu matlab.unittest (class, function-based, script-based) -> chạy bằng TestRunner;
    %     - file khác (hàm/script tự kiểm tra, ví dụ test_simulate_echo.m dạng thường) -> chạy trực tiếp,
    %       không lỗi = PASS, có lỗi = FAIL, cần tham số đầu vào = SKIP.
    %
    %   Kết quả:
    %     test_results/tong_hop_<thời gian>.csv   từng test: chủ, file, tên, kết quả, thời gian, thông báo
    %     test_results/tong_hop_<thời gian>.md    bảng theo thành viên + chi tiết, dán thẳng vào báo cáo
    %     test_results/junit_<thời gian>.xml      báo cáo JUnit của các test kiểu matlab.unittest
    %     docs/bang_theo_doi_sai_so.csv           bảng theo dõi sai số (nếu bật ErrorTable)
    %   Trả về struct out: Results (bảng từng test), PerOwner (tổng theo thành viên), ErrorTable.

    p = inputParser;
    addParameter(p, 'Extra', {}, @(x) ischar(x) || iscellstr(x) || isstring(x));
    addParameter(p, 'ErrorTable', true, @islogical);
    addParameter(p, 'Dashboard', false, @islogical);
    parse(p, varargin{:});
    opt = p.Results;

    import matlab.unittest.TestRunner
    import matlab.unittest.TestSuite
    import matlab.unittest.plugins.XMLPlugin

    root = fileparts(mfilename('fullpath'));
    roots = [{root}, cellstr(opt.Extra)];
    for i = 1:numel(roots)
        addpath(genpath(roots{i}));
    end
    outDir = fullfile(root, 'test_results');
    if ~isfolder(outDir), mkdir(outDir); end
    stamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));

%% 1. Tìm file test
    files = {};
    for i = 1:numel(roots)
        d = dir(fullfile(roots{i}, '**', '*.m'));
        for k = 1:numel(d)
            n = lower(d(k).name(1:end-2));
            if (startsWith(n, 'test') || endsWith(n, 'test')) && ~contains(d(k).folder, 'test_results')
                files{end+1, 1} = fullfile(d(k).folder, d(k).name); %#ok<AGROW>
            end
        end
    end
    files = unique(files, 'stable');
    fprintf('\n== Tìm thấy %d file test ==\n', numel(files));

%% 2. Phân loại: kiểu matlab.unittest hay chạy trực tiếp
    suites = {};  direct = {};
    for i = 1:numel(files)
        try
            s = TestSuite.fromFile(files{i});
            if isempty(s), direct{end+1, 1} = files{i}; else, suites{end+1} = s; end %#ok<AGROW>
        catch
            direct{end+1, 1} = files{i}; %#ok<AGROW>
        end
    end

    rows = struct('Owner', {}, 'File', {}, 'Test', {}, 'Result', {}, 'Seconds', {}, 'Message', {});

%% 3a. Chạy các test kiểu matlab.unittest (một lần, một báo cáo JUnit chung)
    if ~isempty(suites)
        suiteAll = [suites{:}];
        runner = TestRunner.withTextOutput;
        runner.addPlugin(XMLPlugin.producingJUnitFormat(fullfile(outDir, ['junit_' stamp '.xml'])));
        res = runner.run(suiteAll);
        for k = 1:numel(res)
            file = char(suiteAll(k).TestParentName);
            test = char(suiteAll(k).Name);
            if res(k).Failed, status = "FAIL"; elseif res(k).Incomplete, status = "SKIP"; else, status = "PASS"; end
            rows(end+1) = struct('Owner', ownerOf(file, test), 'File', string(file), 'Test', string(test), ...
                    'Result', status, 'Seconds', res(k).Duration, 'Message', detailMessage(res(k))); %#ok<AGROW>
        end
    end

%% 3b. Chạy trực tiếp các file không phải matlab.unittest
    for i = 1:numel(direct)
        [~, nm] = fileparts(direct{i});
        fprintf('\n-- Chạy trực tiếp: %s\n', nm);
        [status, msg, sec] = runDirect(direct{i});
        rows(end+1) = struct('Owner', ownerOf(nm, nm), 'File', string(nm), 'Test', string(nm), ...
                'Result', status, 'Seconds', sec, 'Message', msg); %#ok<AGROW>
    end

%% 4. Tổng hợp theo thành viên
    T = struct2table(rows, 'AsArray', true);
    owners = unique(T.Owner);
    n = numel(owners);
    S = table(owners, zeros(n, 1), zeros(n, 1), zeros(n, 1), zeros(n, 1), ...
            'VariableNames', {'Owner', 'Pass', 'Fail', 'Skip', 'Total'});
    for i = 1:n
        m = T.Owner == owners(i);
        S.Pass(i) = sum(T.Result(m) == "PASS");
        S.Fail(i) = sum(T.Result(m) == "FAIL");
        S.Skip(i) = sum(T.Result(m) == "SKIP");
        S.Total(i) = nnz(m);
    end
    fprintf('\n== TỔNG HỢP THEO THÀNH VIÊN ==\n');
    disp(S);
    fprintf('Tổng: %d PASS, %d FAIL, %d SKIP / %d test\n', sum(S.Pass), sum(S.Fail), sum(S.Skip), sum(S.Total));
    if any(T.Result == "FAIL")
        fprintf('\nCác test FAIL:\n');
        disp(T(T.Result == "FAIL", {'Owner', 'Test', 'Message'}));
    end

    csvFile = fullfile(outDir, ['tong_hop_' stamp '.csv']);
    writetable(T, csvFile, 'Encoding', 'UTF-8');
    mdFile = fullfile(outDir, ['tong_hop_' stamp '.md']);
    writeMarkdown(mdFile, stamp, S, T);
    fprintf('Đã lưu: %s\n        %s\n', csvFile, mdFile);

    out.Results = T;
    out.PerOwner = S;
    out.ErrorTable = [];

%% 5. Bảng theo dõi sai số
    if opt.ErrorTable
        fprintf('\n== Bảng theo dõi sai số (khoảng cách x SNR, 30 lần mỗi ô) ==\n');
        try
            docsDir = fullfile(root, 'docs');
            out.ErrorTable = er_errorTable(er_config, fullfile(docsDir, 'bang_theo_doi_sai_so.csv'), 30);
            e = out.ErrorTable;
            fprintf('%d/%d ô đạt dung sai (%.0f mm). Lệch lớn nhất: %.2f mm. Đã lưu docs/bang_theo_doi_sai_so.csv\n', ...
                    nnz(e.pass), height(e), er_config().tolDistance * 1e3, max(e.maxabs_mm));
        catch ME
            warning('EchoRanger:ErrorTable', 'Không tạo được bảng sai số: %s', ME.message);
        end
    end

%% 6. Dashboard (tùy chọn)
    if opt.Dashboard
        app = EchoRangerDashboard;
        app.loadFile(generateSampleWav());
        out.App = app;
    end
end

function o = ownerOf(file, test)
    %OWNEROF Gán test cho thành viên theo tên file (hoặc tên test với TestTeamModules).
    own8 = {'TestPipeline', 'TestDashboardStream', 'TestDashboardIO'};
    if any(strcmp(file, own8)), o = "TV8"; return; end
    if strcmp(file, 'TestTeamModules'), k = lower(test); else, k = lower(file); end
    if contains(k, 'chirp')
        o = "TV1";
    elseif contains(k, 'simulate') || contains(k, 'record') || contains(k, 'thu_phat')
        o = "TV2";
    elseif contains(k, 'bandpass') || contains(k, 'bpf')
        o = "TV3";
    elseif contains(k, 'matched')
        o = "TV4";
    elseif contains(k, 'envelope') || contains(k, 'hilbert') || contains(k, 'cfar') || contains(k, 'detectpeaks')
        o = "TV5";
    elseif contains(k, 'locali') || contains(k, 'interp') || contains(k, 'tv6')
        o = "TV6";
    elseif contains(k, 'doppler') || contains(k, 'velocity') || contains(k, 'tv7')
        o = "TV7";
    else
        o = "Khác";
    end
end

function msg = detailMessage(r)
    %DETAILMESSAGE Dòng đầu thông báo lỗi/bỏ qua của một test (rỗng nếu không lấy được).
    msg = "";
    try
        rec = r.Details.DiagnosticRecord;
        if ~isempty(rec)
            s = regexprep(char(rec(1).Report), '\s+', ' ');
            if numel(s) > 200, s = s(1:200); end
            msg = string(s);
        end
    catch
    end
end

function [status, msg, sec] = runDirect(filePath)
    %RUNDIRECT Chạy một file hàm/script tự kiểm tra: không lỗi = PASS.
    status = "PASS";  msg = "";
    t0 = tic;
    try
        evalc('run(filePath)');
    catch ME
        if strcmp(ME.identifier, 'MATLAB:minrhs')
            status = "SKIP";  msg = "Cần tham số đầu vào, không chạy trực tiếp được";
        else
            status = "FAIL";  msg = string(regexprep(ME.message, '\s+', ' '));
        end
    end
    sec = toc(t0);
end

function writeMarkdown(file, stamp, S, T)
    %WRITEMARKDOWN Ghi bảng tổng hợp theo thành viên và chi tiết từng test (dán vào báo cáo).
    fid = fopen(file, 'w', 'n', 'UTF-8');
    c = onCleanup(@() fclose(fid));
    fprintf(fid, '# Tổng hợp kiểm thử – %s\n\n', stamp);
    fprintf(fid, '| Thành viên | PASS | FAIL | SKIP | Tổng |\n| --- | --- | --- | --- | --- |\n');
    for i = 1:height(S)
        fprintf(fid, '| %s | %d | %d | %d | %d |\n', S.Owner(i), S.Pass(i), S.Fail(i), S.Skip(i), S.Total(i));
    end
    fprintf(fid, '| **Cả nhóm** | %d | %d | %d | %d |\n\n', sum(S.Pass), sum(S.Fail), sum(S.Skip), sum(S.Total));
    fprintf(fid, 'SKIP = module chưa được cắm vào `app/er_teamHooks.m` hoặc chưa nộp.\n\n');
    fprintf(fid, '## Chi tiết\n\n| Chủ | Test | Kết quả | Thông báo |\n| --- | --- | --- | --- |\n');
    for i = 1:height(T)
        m = strrep(char(T.Message(i)), '|', '/');
        fprintf(fid, '| %s | %s | %s | %s |\n', T.Owner(i), T.Test(i), T.Result(i), m);
    end
end



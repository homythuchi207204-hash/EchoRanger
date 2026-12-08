function results = run_all_tests()
    %RUN_ALL_TESTS Chạy toàn bộ unit test trong tests/ và lưu kết quả vào test_results/.
    %   Dùng trước mỗi Pull Request:  >> run_all_tests
    %   Sinh ra:  test_results/junit_<thời gian>.xml  (báo cáo JUnit)
    %             test_results/summary_<thời gian>.txt (tóm tắt, đính kèm vào PR)
    %   Test "Incomplete" = module chưa nộp (bình thường ở Tuần 1).

    import matlab.unittest.TestRunner
    import matlab.unittest.TestSuite
    import matlab.unittest.plugins.XMLPlugin

    root = fileparts(mfilename('fullpath'));
    addpath(fullfile(root, 'app'));
    outDir = fullfile(root, 'test_results');
    if ~isfolder(outDir), mkdir(outDir); end
    stamp = char(datetime('now', 'Format', 'yyyyMMdd_HHmmss'));

    suite  = TestSuite.fromFolder(fullfile(root, 'tests'));
    runner = TestRunner.withTextOutput;
    runner.addPlugin(XMLPlugin.producingJUnitFormat(fullfile(outDir, ['junit_' stamp '.xml'])));
    results = runner.run(suite);
    line = sprintf('%s | %d pass, %d fail, %d chưa hoàn thành (bỏ qua) / %d test', ...
            stamp, nnz([results.Passed]), nnz([results.Failed]), nnz([results.Incomplete]), numel(results));
    fprintf('\n== %s ==\n', line);

    fid = fopen(fullfile(outDir, ['summary_' stamp '.txt']), 'w');
    fprintf(fid, '%s\n\n', line);
    fprintf(fid, '%-60s %s\n', 'Test', 'Kết quả');
    for k = 1:numel(results)
        status = 'PASS';
        if results(k).Failed, status = 'FAIL'; elseif results(k).Incomplete, status = 'SKIP (chưa nộp)'; end
        fprintf(fid, '%-60s %s\n', results(k).Name, status);
    end
    fclose(fid);
end


